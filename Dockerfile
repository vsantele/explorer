FROM node:20-bookworm-slim

ARG SKIP_GRAMMAR=false
ARG SKIP_BUILD_APP=false
ARG SKIP_DATASETS=false

ENV DEBIAN_FRONTEND=noninteractive
RUN echo "SKIP_GRAMMAR: $SKIP_GRAMMAR" \
    && echo "SKIP_BUILD_APP: $SKIP_BUILD_APP" \
    && echo "SKIP_DATASETS: $SKIP_DATASETS" \
    && apt-get update && apt-get install -y libatomic1 \
    && if [ "$SKIP_GRAMMAR" != "true" ] ; then apt-get update && apt-get install -y openjdk-17-jdk python3 ; else echo "Skipping openjdk installation as grammar generation is skipped" ; fi \
    && if [ "$SKIP_DATASETS" != "true" ] ; then apt-get update && apt-get install -y git ; else echo "Skipping git installation as dataset fetch is skipped" ; fi
# Copy app
COPY --chown=node:node . /home/node/app

# Make data and database directories
RUN mkdir -p /database \
    && mkdir -p /data \
    && chown -R node:node /database \
    && chown -R node:node /data


# Switch to node user
USER node

# Set working directory
WORKDIR /home/node/app

# Install dependencies, generate grammar, and reduce size of kuzu node module
# Done in one step to reduce image size
RUN npm install &&\
    if [ "$SKIP_GRAMMAR" != "true" ] ; then npm run generate-grammar-prod ; else echo "Skipping grammar generation" ; fi \
    && rm -rf node_modules/kuzu/prebuilt node_modules/kuzu/kuzu-source \
    && if [ "$SKIP_DATASETS" != "true" ] ; then npm run fetch-datasets ; else echo "Skipping dataset fetch" ; fi \
    && if [ "$SKIP_BUILD_APP" != "true" ] ; then npm run build ; else echo "Skipping build" ; fi

# Expose port
EXPOSE 8000

# Set environment variables
ENV NODE_ENV=production
ENV PORT=8000
ENV KUZU_DIR=/database

# Run app
ENTRYPOINT ["node", "src/server/index.js"]
