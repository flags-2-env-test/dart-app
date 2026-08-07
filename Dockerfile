FROM dart:3.5@sha256:3f3877b9a75a1695dd284151d2dab5787bc6cefd04313b6a8e0bee98230d347b

WORKDIR /app

RUN apt-get update \
 && apt-get install -y --no-install-recommends build-essential make \
 && rm -rf /var/lib/apt/lists/*

COPY .vendor/.zed/oresoftware/flags-2-env ./.vendor/.zed/oresoftware/flags-2-env
RUN make -C .vendor/.zed/oresoftware/flags-2-env clean && make -C .vendor/.zed/oresoftware/flags-2-env shared

COPY .cli-flags.toml ./
COPY pubspec.yaml pubspec.lock ./
COPY src ./src

# pub has no environment-variable path override, so the dependency is wired as
# an explicit path entry in pubspec.yaml pointing into [install].dir.
RUN dart pub get --enforce-lockfile

# Compiled ahead of time rather than run through `dart run`, which wants to
# write into .dart_tool/ at execution time and would need a writable /app.
RUN dart compile exe src/demo.dart -o /tmp/demo

RUN useradd --create-home --shell /bin/sh --uid 10001 fixture
USER fixture

CMD ["/tmp/demo"]
