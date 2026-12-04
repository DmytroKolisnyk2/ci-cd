FROM python:3.12.16-trixie

WORKDIR /app

# Dependencies first: this layer is reused until requirements.txt changes,
# so editing app.py does not reinstall anything.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY app.py .

# Documentation only. The port is published by `docker run -p` or compose `ports:`.
EXPOSE 8080
CMD ["python", "app.py"]
