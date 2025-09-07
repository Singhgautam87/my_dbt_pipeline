from airflow import DAG
from airflow.operators.bash import BashOperator
from datetime import datetime, timedelta

default_args = {
    'owner': 'airflow',
    'depends_on_past': False,
    'retries': 1,
    'retry_delay': timedelta(minutes=5),
}

dag = DAG(
    'dbt_realtime_incremental_pipeline',
    default_args=default_args,
    description='Real-time CDC-enabled dbt pipeline with data quality',
    schedule_interval='*/5 * * * *',  # every 5 minutes
    start_date=datetime(2023, 1, 1),
    catchup=False,
)

dbt_seed = BashOperator(
    task_id='dbt_seed',
    bash_command='cd /home/ubuntu/dbt_projects/etl1 && dbt seed',
    dag=dag,
)

dbt_run = BashOperator(
    task_id='dbt_run_incremental',
    bash_command='cd /home/ubuntu/dbt_projects/etl1 && dbt run --select clean_customers clean_claims fct_claims_incremental dim_customer_incremental',
    dag=dag,
)

dbt_test = BashOperator(
    task_id='dbt_test',
    bash_command='cd /home/ubuntu/dbt_projects/etl1 && dbt test',
    dag=dag,
)

soda_scan = BashOperator(
    task_id='soda_scan',
    bash_command='cd /home/ubuntu/dbt_projects/etl1 && soda scan -d postgresdb -c models/soda.yml --output csv > soda_validation_results.csv',
    dag=dag,
)

dbt_seed >> dbt_run >> dbt_test >> soda_scan
