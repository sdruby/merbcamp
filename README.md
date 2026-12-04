Merbcamp
========

## Getting started

### Clone the app
1. `cd Sites/` (or wherever you like to store projects locally)
2. `git clone git@github.com:sdruby/merbcamp.git merbcamp`

### Configure the app and bundle install
1. Switch to Ruby 4.0.10 with the Ruby version manager of your choice (this
should happen automatically from the `.ruby-version` file)
2. `bundle install`

### Launch the app
1. Run `bundle exec foreman start` to launch the app.

You don't need Docker to run the app locally. The `Dockerfile` is only used
when the app is built on the droplet.

## Deploy the app
The app is hosted on a dokku-managed droplet on Digital Ocean.

1. `git remote add droplet dokku@droplet.mokolabs.com:merbcamp` to add droplet remote
2. `git push droplet main` to deploy the changes

### The droplet

| | |
|---|---|
| Host | `droplet.mokolabs.com` (Digital Ocean) |
| OS | Ubuntu 20.04 LTS |
| Dokku | 0.24.8, Docker 20.10.24, containerd 1.6.33 |
| App name | `merbcamp` |
| Domains | `merbcamp.com`, `www.merbcamp.com`, `merbcamp.droplet.mokolabs.com` |
| Proxy | nginx, `http:80:5000` and `https:443:5000` |
| TLS | Let's Encrypt, via the `dokku-letsencrypt` plugin (renews automatically) |
| Other apps | `galacticaa`, `summerofrails`, `default` |

Two ways to connect:

- `ssh dokku@droplet.mokolabs.com <command>` runs a single dokku command
  (e.g. `ssh dokku@droplet.mokolabs.com ps:report merbcamp`). This is what
  `git push droplet` uses.
- `ssh root@droplet.mokolabs.com` (the `droplet` alias) opens a root shell, where
  you can run `dokku <command>` directly.

Too many SSH connections in a short time get refused for a minute or so. If you
need to run several commands, open one root shell and run them there.

### How the app is built

Dokku builds the app from the `Dockerfile`, using the official
`ruby:4.0.10-slim` image. The herokuish builder in dokku 0.24.8 only supports the
heroku-18 stack, which doesn't have Ruby 4, so every app on the droplet now
builds from its own Dockerfile and the herokuish image has been removed.

Ruby 4 images need Docker 20.10.10 or newer. On older Docker, the default
seccomp filter blocks system calls that current glibc and musl rely on: builds
fail at the first `apt-get` and Ruby can't start threads. In December 2026,
the droplet's Docker was upgraded from 19.03.13 to 20.10.24 for this reason.

`docker-ce`, `docker-ce-cli` and `containerd.io` are held with `apt-mark hold`.
Docker 23 and newer build with BuildKit by default, which dokku 0.24 wasn't
built for. Upgrade dokku before upgrading Docker past 20.10
(`apt-mark unhold docker-ce docker-ce-cli containerd.io` to release them).

Restarting Docker restarts every app on the droplet. Apps that exit cleanly
(like `default`) don't come back by themselves, so check `docker ps` afterwards
and run `dokku ps:start <app>` for any that are missing.

The container listens on port 5000, which matches the proxy's port map, so
nginx and the TLS certificates don't need any changes. If a build or start
fails, dokku keeps the running container serving traffic.

The droplet only has 1 GB of RAM, shared by every app on it. The `Dockerfile`
sets `MALLOC_ARENA_MAX=2`, which stops glibc from giving each Puma thread its
own memory pool and keeps the container at about 40–50 MB.

When you upgrade Ruby, update all three of these together:

1. `.ruby-version`
2. The `ruby` line in the `Gemfile`
3. Both `FROM` lines in the `Dockerfile`

Then run `bundle install` locally and commit the new `Gemfile.lock`. If the
versions don't match, Bundler stops the build.

### Useful commands

- `ssh dokku@droplet.mokolabs.com logs merbcamp -t` tails the app's logs
- `ssh dokku@droplet.mokolabs.com ps:restart merbcamp` restarts the app
- `ssh dokku@droplet.mokolabs.com ps:report merbcamp` shows container status
- `ssh dokku@droplet.mokolabs.com letsencrypt:list` shows certificate expiry dates

To roll back, push the previous commit (`git push droplet <sha>:main --force`).

### Gotchas

- Changes not showing up locally? This is because the app is set to cache pages by default. If you make local changes, you may not see them until the caching is removed or expires on its own. To review the caching, remove the cache control headers in `app.rb`.
