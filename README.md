# Homeassistant Components dev Helper

This helper branch helps to test custom components development against latest version of home assistant.

## How to add a new submodule:

```bash
git submodule add <git-url> ./src/<submodule-path>/
```

where: 
    - <git-url> is the repository url
    - <submodule-path> is the local path.

Custom components should have the classic folder structure:
```
custom_components/<submodule-path>/
│── __init__.py
│── ...
│── manifest.json
│── config_flow.py
README.md
```

in order to easily integrate withing this testing project:

- create a new docker-compose-<submodule-path>.yml files under .dev/docker containing:
```yaml
services:
  ha:
    volumes:
      - ../../src/<submodule-path>/custom_components/<submodule-path>:/config/custom_components/<submodule-path>
```

add your new docker-compose-<submodule-path>.yml to the build files by editing cmd/run

```bash
...
COMPOSE="-f docker-compose.yml"
COMPOSE="${COMPOSE} -f docker-compose-<submodule-path1>.yml"
...
COMPOSE="${COMPOSE} -f docker-compose-<submodule-path2>.yml"
...
```

run
```bash
cmd/run
```
on a bash shell and start configuring your instance.