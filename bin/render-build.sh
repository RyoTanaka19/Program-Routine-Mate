!/usr/bin/env bash
# exit on error
set -o errexit

bundle install
bundle exec rake assets:precompile
bundle exec rake assets:clean
# db:migrate:reset は、利用者の記録がすべて消えるので使わない
bundle exec rake db:migrate
