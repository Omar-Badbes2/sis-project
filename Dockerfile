FROM debian:bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends \
    g++ make pkg-config libpqxx-dev && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY Makefile ./
COPY include/ include/
COPY src/ src/
COPY tests/unit.cpp tests/
RUN make unit && make all

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
    libpqxx-6.4 && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --shell /usr/sbin/nologin sis
COPY --from=build /src/build/sis /usr/local/bin/sis
USER sis
WORKDIR /home/sis
ENV SIS_LOG_FILE=/tmp/sis.log
CMD ["sleep", "infinity"]
