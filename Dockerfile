FROM dart:3.5

WORKDIR /app

RUN apt-get update \
 && apt-get install -y --no-install-recommends build-essential make \
 && rm -rf /var/lib/apt/lists/*

COPY .vendor/.zed/oresoftware/flags-2-env ./.vendor/.zed/oresoftware/flags-2-env
RUN make -C .vendor/.zed/oresoftware/flags-2-env clean && make -C .vendor/.zed/oresoftware/flags-2-env shared

COPY .cli-flags.toml ./
COPY pubspec.yaml ./
COPY src ./src

# pub has no environment-variable path override, so the dependency is wired as
# an explicit path entry in pubspec.yaml pointing into [install].dir.
RUN dart pub get

CMD ["dart", "run", "src/demo.dart"]
