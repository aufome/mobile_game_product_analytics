from datetime import datetime, timedelta
from airflow import DAG
from airflow.providers.google.cloud.transfers.gcs_to_bigquery import GCSToBigQueryOperator
from airflow.providers.google.cloud.operators.bigquery import BigQueryInsertJobOperator

# Default arguments for the DAG
default_args = {
    'owner': 'data_team',
    'depends_on_past': False,
    'email_on_failure': True,
    'email_on_retry': False,
    'retries': 1,
    'retry_delay': timedelta(minutes=5),
}

# Define the DAG
with DAG(
    'mobile_game_daily_etl',
    default_args=default_args,
    description='Daily ELT pipeline for Mobile Game data from GCS to BigQuery',
    schedule_interval='@daily',
    start_date=datetime(2026, 1, 1),
    catchup=False,
    tags=['mobile_game', 'monetization', 'product'],
) as dag:

    # 1. Load Raw CSVs from Google Cloud Storage into BigQuery (Bronze Layer)
    load_sessions_gcs_to_bq = GCSToBigQueryOperator(
        task_id='load_sessions_gcs_to_bq',
        bucket='mobile_game_raw_data',
        source_objects=['sessions/{{ ds }}/*.csv'],
        destination_project_dataset_table='mobile_game.staging.sessions',
        schema_fields=[
            {'name': 'user_id', 'type': 'INTEGER', 'mode': 'REQUIRED'},
            {'name': 'session_id', 'type': 'INTEGER', 'mode': 'REQUIRED'},
            {'name': 'event_time', 'type': 'TIMESTAMP', 'mode': 'REQUIRED'},
            {'name': 'session_length_sec', 'type': 'INTEGER', 'mode': 'NULLABLE'},
        ],
        write_disposition='WRITE_APPEND',
    )

    load_purchases_gcs_to_bq = GCSToBigQueryOperator(
        task_id='load_purchases_gcs_to_bq',
        bucket='mobile_game_raw_data',
        source_objects=['purchases/{{ ds }}/*.csv'],
        destination_project_dataset_table='mobile_game.staging.purchases',
        autodetect=True,
        write_disposition='WRITE_APPEND',
    )

    # 2. Transform raw data into aggregated analytical marts (Gold Layer)
    # This task runs a BigQuery script to calculate the daily ARPDAU
    calculate_daily_arpdau = BigQueryInsertJobOperator(
        task_id='calculate_daily_arpdau',
        configuration={
            "query": {
                "query": "{% include 'sql/calculate_arpdau.sql' %}"
            }
        }
    )

    # This task runs a BigQuery script to calculate Cohort Retention
    calculate_cohort_retention = BigQueryInsertJobOperator(
        task_id='calculate_cohort_retention',
        configuration={
            "query": {
                "query": "{% include 'sql/calculate_retention.sql' %}"
            }
        }
    )

    # Set task dependencies
    [load_sessions_gcs_to_bq, load_purchases_gcs_to_bq] >> calculate_daily_arpdau
    [load_sessions_gcs_to_bq] >> calculate_cohort_retention
