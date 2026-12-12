FROM python:3.12-slim-bookworm
RUN useradd -m -u 1000 app
WORKDIR /srv
COPY requirements.txt requirements-dev.txt ./
ARG DEV=0
RUN pip install --no-cache-dir -r $([ "$DEV" = 1 ] && echo requirements-dev.txt || echo requirements.txt)
COPY app ./app
COPY tests ./tests
USER app
EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--no-access-log"]
