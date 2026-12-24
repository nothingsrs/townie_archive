#!/usr/bin/env bash
# Render runs this before each deploy. The database is prepared afterwards, by the pre-deploy command.
set -o errexit

bundle install
bin/rails assets:precompile
bin/rails assets:clean
