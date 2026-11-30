ARG RUBY_VERSION=4.0.10
FROM ruby:${RUBY_VERSION}-slim

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libpq-dev libyaml-dev curl postgresql-client && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /rails
COPY Gemfile Gemfile.lock ./
RUN gem install foreman && bundle install

EXPOSE 3000
CMD ["foreman", "start", "-f", "Procfile.api"]
