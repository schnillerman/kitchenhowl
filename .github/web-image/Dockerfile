# KitchenHowl image: the backend image plus the web app (PWA), built by the test pipeline.
# uwsgi serves the web app and the API on port 8080 (wsgi.ini:web), like the upstream all-in-one image.
# Build context: the output of "flutter build web" (kitchenowl/build/web).
ARG BASE
FROM ${BASE}

COPY --chown=kitchenowl:kitchenowl . /var/www/web/kitchenowl

CMD ["--ini", "wsgi.ini:web", "--gevent", "200", "--max-fd", "1048576"]
EXPOSE 8080
