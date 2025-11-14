
# Dokumentasi CI/CD Docker

Sebuah dokumentasi teknis cara membuat CI/CD pipeline pada gitlab ke docker container.




## Tech

**Tech:** Docker, Nginx, PHP


## Virtual Machine

Buat VM dengan spesifikasi yang mumpuni untuk aplikasi yang akan dideploy. Contoh sebagai berikut.

`CPU: 1-2Cores`

`RAM: 2-4GB`

`Storage: 50GB`


## Preparation

Instalasi Docker pada VM:

```bash
# 1. download the script
#
#   $ curl -fsSL https://get.docker.com -o install-docker.sh
#
# 2. verify the script's content
#
#   $ cat install-docker.sh
#
# 3. run the script with --dry-run to verify the steps it executes
#
#   $ sh install-docker.sh --dry-run
#
# 4. run the script either as root, or using sudo to perform the installation.
#
#   $ sudo sh install-docker.sh
```

Reference: [Script Instalasi Docker](get.docker.com)

=============================================================

Pembuatan Gitlab-Runner lokal (OPSIONAL)

Dapat dilakukan jika memang diperlukan, tetapi lebih baik menggunakan runner lokal. Berikut cara setup

```
1. Masuk ke dalam Gitlab Project
2. Settings > CI/CD > Dropdown Runners
3. Create project runner
4. Berikan tags pada runner untuk membedakan runner-runner yang lain
5. Kemudian Create runner
6. Pilih platform OS runner. Contoh disini pakai Linux
7. Klik "How do I install GitLab Runner?"
8. Ikuti step-step disana
9. Jika sudah ikuti step-step dibawah tulisan "How do I install GitLab Runner?"
10. Disini saya menggunakan docker as executor. Jika butuh yang lain liat dokumentasi
11. Jika sudah semua, maka gitlab akan mendeteksi runner lokal yang sudah dikonfig
12. Diingat-ingat tags yang dibuat. Contoh disini "runner-lokal"

```

Reference: Semua sudah ada tertera didashboard diatas
## Pembuatan CI/CD

Pembuatan Dockerfile untuk mem-build aplikasi kedalam image docker. Contoh:

```
FROM php:8.2-fpm

WORKDIR /var/www/html

COPY src/ /var/www/html/

RUN chown -R www-data:www-data /var/www/html

EXPOSE 9000
CMD ["php-fpm"]
```

*NOTE

- Setiap aplikasi memiliki perbedaan dalam melakukan deployment
- Komunikasikan dengan team developer aplikasi agar lebih jelas
- Adjust Dockerfile sesuai dengan kebutuhan aplikasi


Reference: [Dockerfile Lengkap](https://github.com/markhilton/docker-php-fpm/blob/master/8.2/Dockerfile)

=============================================================

Pembuatan file gitlab-ci.yml untuk script CI/CD-nya. Contoh:

```
stages:
  - test
  - build
  - deploy

variables:
  IMAGE_NAME: php-app
  DEPLOY_PORT: 9000
  NETWORK: app-network

test:
  stage: test
  tags: ["runner-lokal"]
  script:
    - echo "🔍 Cek index.php berisi 'oke' dan 'halo'..."
    - |
      if grep -qi "oke" src/index.php && grep -qi "halo" src/index.php; then
        echo "✅ Test PASS"
      else
        echo "❌ Test FAIL"
        exit 1
      fi
  only:
    - main

build:
  stage: build
  tags: ["runner-lokal"]
  image: docker:latest
  script:
    - echo "🚧 Build Docker image..."
    - docker build -t $IMAGE_NAME:$CI_COMMIT_SHA .
  only:
    - main

deploy:
  stage: deploy
  tags: ["runner-lokal"]
  image: docker:latest
  script:
    - echo "🚀 Deploy container ke host..."
    - docker stop php-$CI_COMMIT_SHA || true
    - docker rm php-$CI_COMMIT_SHA || true
    - docker run -d \
        --name php-$CI_COMMIT_SHA \
        --network $NETWORK \
        --network-alias php \
        --restart unless-stopped \
        $IMAGE_NAME:$CI_COMMIT_SHA
    - docker exec nginx nginx -t
    - docker exec nginx nginx -s reload
  only:
    - main

```

*NOTE

- Setiap aplikasi memiliki perbedaan dalam melakukan testing dan building image
- Komunikasikan dengan team developer aplikasi agar lebih jelas
- Adjust tags sesuai dengan runner yang telah diregistrasi

Reference: [Gitlab CI YAML Syntax](https://docs.gitlab.com/ci/yaml)

==============================================================

*Lakukan push ke repo utama*

## POST CI/CD

Pembuatan config nginx ```$root_file/nginx/conf.d/default.conf``` Contoh:

```
server {
    listen 80;
    server_name _;

    root /var/www/html;
    index index.php index.html;

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    location ~ \.php$ {
        include fastcgi_params;
        fastcgi_pass php:9000;
        fastcgi_index index.php;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
    }
}
```

Reference:
- ```listen``` = port yang akan diexport pada webserver
- ```server_name``` = domain, jika ada, jika IP buat seperti Contoh
- ```fastcgi_pass``` = fcm pass, disini karena menggunakan docker jadi langsung pakai network alias ```php``` dengan port ```9000```

==============================================================

Pembuatan ```docker-compose.yml``` untuk deployment nginx-nya. Contoh:
```
services:
  nginx:
    image: nginx:stable
    container_name: nginx
    ports:
      - "8080:80"
    volumes:
      - ./nginx/conf.d:/etc/nginx/conf.d:ro
      - ./src:/var/www/html:ro
    networks:
      - app-network
    restart: unless-stopped

networks:
  app-network:
    external: true
```

Reference: [Docker compose getting started](https://docs.docker.com/compose/gettingstarted)

==============================================================

Buat network docker terlebih dahulu.

```sudo docker network create app-network```

Sesuaikan dengan ```docker-compose.yml```

Jalankan perintah berikut:

```sudo docker compose up -d --build```

**SELESAI,** bisa dicoba untuk test push ke main branch apakah berjalan dengan lancar