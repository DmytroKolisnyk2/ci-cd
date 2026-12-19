# ---- build: the full image has gcc and headers, in case a dependency has to compile
FROM python:3.12.16-trixie AS build

RUN python -m venv /opt/venv
ENV PATH=/opt/venv/bin:$PATH

# Dependencies first: this layer is reused until requirements.txt changes.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# ---- runtime: slim base, only the installed packages come across, no toolchain
FROM python:3.12.16-slim-trixie

# Fixed numeric uid, so the user can be checked from outside (runAsNonRoot, volume ownership).
# /data is where the file counter lives; it has to belong to that user.
RUN useradd --system --uid 10001 --no-create-home --shell /usr/sbin/nologin app \
    && mkdir /data \
    && chown app:app /data

COPY --from=build /opt/venv /opt/venv
ENV PATH=/opt/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app
COPY app.py .

USER 10001

# Documentation only. The port is published by `docker run -p` or compose `ports:`.
EXPOSE 8080
CMD ["python", "app.py"]
