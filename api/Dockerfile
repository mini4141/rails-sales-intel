FROM ruby:3.3-slim-bookworm AS build
RUN apt-get update && apt-get install -y --no-install-recommends build-essential curl ca-certificates && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4 && rm -rf /usr/local/bundle/cache
# CA bundle for TLS to Amazon DocumentDB (unused locally).
RUN curl -fsSL -o /tmp/global-bundle.pem https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem

FROM ruby:3.3-slim-bookworm
RUN useradd -m -u 1000 app && mkdir -p /data/imports /app/tmp && chown -R app /data /app
WORKDIR /app
COPY --from=build /usr/local/bundle /usr/local/bundle
COPY --from=build /tmp/global-bundle.pem /app/certs/global-bundle.pem
COPY --chown=app . .
ENV RAILS_ENV=production IMPORT_DIR=/data/imports
USER app
EXPOSE 3000 9394
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
