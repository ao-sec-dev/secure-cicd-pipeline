# Example workload for the pipeline: a static HTTP server on port 8080 as a non-root user.
FROM busybox:1.36.1
RUN adduser -D -u 10001 app
USER 10001
EXPOSE 8080
CMD ["httpd", "-f", "-p", "8080", "-h", "/tmp"]
