FROM astrocrpublic.azurecr.io/runtime:3.4-1

# dbt v2 is one binary. No Python packages are needed to run it.
USER root
RUN curl -fsSL https://public.cdn.getdbt.com/fs/install/install.sh | sh -s -- --update \
    && install -m 0755 "$HOME/.local/bin/dbt" /usr/local/bin/dbt
USER astro
