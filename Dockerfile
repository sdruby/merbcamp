# Build stage: compile gems (Puma has a C extension)
FROM ruby:4.0.10-slim AS build
RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends build-essential && \
    rm -rf /var/lib/apt/lists/*
WORKDIR /app
ENV BUNDLE_WITHOUT=development \
    BUNDLE_DEPLOYMENT=1 \
    BUNDLE_PATH=/usr/local/bundle
COPY Gemfile Gemfile.lock .ruby-version ./
RUN bundle install

# Runtime stage: slim image with just Ruby, the gems and the site
FROM ruby:4.0.10-slim
WORKDIR /app
# MALLOC_ARENA_MAX=2 stops glibc creating a memory pool per Puma thread
ENV RACK_ENV=production \
    PORT=5000 \
    MALLOC_ARENA_MAX=2 \
    BUNDLE_WITHOUT=development \
    BUNDLE_DEPLOYMENT=1 \
    BUNDLE_PATH=/usr/local/bundle
COPY --from=build /usr/local/bundle /usr/local/bundle
COPY . .
EXPOSE 5000
CMD ["sh", "-c", "bundle exec puma -p $PORT -e production"]
