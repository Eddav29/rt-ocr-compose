FROM python:3.12.9-slim-bookworm
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PIP_NO_CACHE_DIR=1 OMP_NUM_THREADS=2 MKL_NUM_THREADS=2
WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends libglib2.0-0 libgomp1 libgl1 libsm6 libxext6 libxrender1 && rm -rf /var/lib/apt/lists/*
COPY requirements/base.txt requirements/prod.txt ./requirements/
RUN pip install --upgrade pip && pip install --index-url https://download.pytorch.org/whl/cpu torch==2.15.0 torchvision==0.29.2 && pip install --no-cache-dir -r requirements/prod.txt
COPY src ./src
COPY dataset ./dataset
CMD ["uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "1"]
