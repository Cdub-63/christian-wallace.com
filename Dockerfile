FROM nginx:alpine
RUN apk upgrade --no-cache
COPY nginx.conf /etc/nginx/nginx.conf
COPY default.conf /etc/nginx/conf.d/default.conf
COPY site/ /usr/share/nginx/html/
ARG BUILD_SHA=dev
RUN short="$(printf '%.7s' "$BUILD_SHA")" && \
    sed -i "s|<span id=\"build-sha\">dev</span>|<span id=\"build-sha\">${short}</span>|" /usr/share/nginx/html/*.html
