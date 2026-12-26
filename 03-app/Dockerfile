#Small official python image (matches local python 3.14)
FROM python:3.14-slim

# Apply the latest Debian security fixes on top of the base image
RUN apt-get update \
 && apt-get upgrade -y --no-install-recommends \
 && rm -rf /var/lib/apt/lists/*

#Don't write .pyc files; print logs immediately (important for docker logs / Cloudwatch)
ENV PYTHONDONTWRITEBYTECODE=1 \	
    PYTHONUNBUFFERED=1


WORKDIR /app

#Install dependencies FIRST so this layer is cached when only app code changes
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

#Don't run as root inside the container
RUN useradd --create-home appuser
USER appuser

EXPOSE 8080


# Docker checks /health every 30s and marks the container healthy/unhealthy
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8080/health')" || exit 1

# Production web server: 2 workers, access logs to stdout
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "2", "--access-logfile", "-", "app:app"]
