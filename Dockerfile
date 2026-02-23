FROM ubuntu:20.04

ENV DEBIAN_FRONTEND=noninteractive \
    MYSQL_BASE_VERSION=8.0.15 \
    MYSQL_TARBALL=mysql-8.0.15-linux-glibc2.12-x86_64.tar.xz \
    MYSQL_HOME=/opt/mysql

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    wget \
    xz-utils \
    libaio1 \
    libncurses5 \
    libtinfo5 \
    libnuma1 \
    tzdata \
    procps \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd -r mysql && useradd -r -g mysql -s /bin/false mysql \
    && mkdir -p /var/lib/mysql /var/lib/mysql-keyring /var/run/mysqld /docker-entrypoint-initdb.d /etc/mysql/conf.d \
    && chown -R mysql:mysql /var/lib/mysql /var/lib/mysql-keyring /var/run/mysqld

RUN wget -q "https://downloads.mysql.com/archives/get/p/23/file/${MYSQL_TARBALL}" -O /tmp/mysql.tar.xz \
    && tar -xJf /tmp/mysql.tar.xz -C /opt \
    && ln -s /opt/mysql-${MYSQL_BASE_VERSION}-linux-glibc2.12-x86_64 ${MYSQL_HOME} \
    && rm /tmp/mysql.tar.xz

ENV PATH="${MYSQL_HOME}/bin:${PATH}"

COPY docker/mysql/my.cnf /etc/mysql/my.cnf
COPY docker/mysql/conf.d/performance.cnf /etc/mysql/conf.d/performance.cnf
COPY docker/mysql/init/ /docker-entrypoint-initdb.d/
COPY docker/mysql/entrypoint.sh /usr/local/bin/entrypoint.sh

RUN chmod +x /usr/local/bin/entrypoint.sh

VOLUME ["/var/lib/mysql"]

EXPOSE 3306

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["mysqld", "--defaults-file=/etc/mysql/my.cnf", "--user=mysql", "--console"]
