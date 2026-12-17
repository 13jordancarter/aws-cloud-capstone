import os
import socket
from datetime import datetime, timezone

import boto3
from botocore.exceptions import BotoCoreError, ClientError
from flask import Flask, jsonify

app = Flask(__name__)


#All config comes from environment variables, nothing hardcoded
APP_VERSION = os.environ.get("APP_VERSION", "local")
CONFIG_BUCKET = os.environ.get("CONFIG_BUCKET")
CONFIG_KEY = os.environ.get("CONFIG_KEY", "config/message.txt")
PARAM_NAME = os.environ.get("PARAM_NAME")
AWS_REGION = os.environ.get("AWS_REGION", "us-east-1")


@app.route("/")
def home():
    return jsonify(
        app="aws-cloud-capstone",
        message="Deployed automatically by GitHub Actions!",
        version=APP_VERSION,
        host=socket.gethostname(),
    )


@app.route("/health")
def health():
    return jsonify(status="ok", time=datetime.now(timezone.utc).isoformat()), 200


@app.route("/info")
def info():
    result = {"s3": "not configured", "ssm_parameter": "not configured"}

    if CONFIG_BUCKET:
        try:
            s3 = boto3.client("s3", region_name=AWS_REGION)
            obj = s3.get_object(Bucket=CONFIG_BUCKET, Key=CONFIG_KEY)
            result["s3"] = obj["Body"].read().decode("utf-8").strip()
        except (BotoCoreError, ClientError) as err:
            result["s3"] = f"ERROR: {err}"

    if PARAM_NAME:
        try:
            ssm = boto3.client("ssm", region_name=AWS_REGION)
            param = ssm.get_parameter(Name=PARAM_NAME, WithDecryption=True)
            value = param["Parameter"]["Value"]
            # Prove we can read the secret without ever displaying it
            result["ssm_parameter"] = f"retrieved ({len(value)} characters, value hidden)"
        except (BotoCoreError, ClientError) as err:
            result["ssm_parameter"] = f"ERROR: {err}"

    return jsonify(result)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
