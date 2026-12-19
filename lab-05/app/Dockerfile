# ---- build: the full image has gcc and headers, in case a dependency has to compile
FROM python:3.12.16-trixie AS build

RUN python -m venv /opt/venv
ENV PATH=/opt/venv/bin:$PATH

# Dependencies first: this layer is reused until requirements.txt changes.
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# ---- runtime: slim base, only the installed packages come across, no toolchain
FROM python:3.12.16-slim-trixie

RUN useradd --system --uid 10001 --no-create-home --shell /usr/sbin/nologin app

COPY --from=build /opt/venv /opt/venv
ENV PATH=/opt/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# The commit this image was built from. The digest cannot be baked in: it is the
# hash of the finished image, so the deployment sets IMAGE_DIGEST instead.
ARG GIT_SHA=unknown
ENV GIT_SHA=$GIT_SHA

WORKDIR /app
COPY app.py .

USER 10001

EXPOSE 8080
CMD ["python", "app.py"]
