import os
from dotenv import load_dotenv
from contextlib import contextmanager

import psycopg2
from psycopg2.extras import RealDictCursor

# Load variables from .env file
load_dotenv()


def get_analytics_db_config() -> dict:
    return {
        "host": os.getenv(
            "ANALYTICS_DB_HOST", "docker_analytics_postgres"
        ),  # Use the service name defined in docker-compose
        "port": int(os.getenv("ANALYTICS_DB_PORT", "5432")),
        "dbname": os.getenv("ANALYTICS_POSTGRES_DB", "taxops_analytics"),
        "user": os.getenv("ANALYTICS_POSTGRES_USER", "taxops_analytics"),
        "password": os.getenv("ANALYTICS_POSTGRES_PASSWORD", "taxops_analytics"),
    }


@contextmanager
def analytics_connection():
    config = get_analytics_db_config()
    conn = psycopg2.connect(**config)
    try:
        yield conn
        conn.commit()
    except Exception:
        conn.rollback()
        raise
    finally:
        conn.close()


@contextmanager
def analytics_cursor(cursor_factory=RealDictCursor):
    with analytics_connection() as conn:
        with conn.cursor(cursor_factory=cursor_factory) as cur:
            yield cur


def execute_sql(sql: str, params=None):
    with analytics_cursor() as cur:
        cur.execute(sql, params)
        return cur.fetchall() if cur.description else []
