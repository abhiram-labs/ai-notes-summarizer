FROM python:3.14-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1

ENV PYTHONUNBUFFERED=1

COPY requirements.txt .

RUN python -m pip install --no-cache-dir -r requirements.txt

RUN useradd --create-home appuser

COPY --chown=appuser:appuser . .

# Give appuser permission to write in /app
RUN chown appuser:appuser /app

RUN mkdir -p /app/data && chown -R appuser:appuser /app/data

RUN apt-get update && apt-get install -y curl

# Run as non-root
USER appuser

EXPOSE 8000

# basic Docker health check
HEALTHCHECK CMD curl -f http://localhost:8000/ || exit 1

# Start application without development reload
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]