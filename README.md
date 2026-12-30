# Ward packages for Linux

The signed apt and dnf repositories of [Ward](https://github.com/RicardoRB/ward-ai), for x86_64 and ARM64.

## Debian and Ubuntu

```bash
sudo install -d -m 0755 /etc/apt/keyrings
sudo curl -fsSL -o /etc/apt/keyrings/ward.asc https://ward-ai-hq.github.io/linux-packages/ward.asc
sudo curl -fsSL -o /etc/apt/sources.list.d/ward.sources https://ward-ai-hq.github.io/linux-packages/ward.sources
sudo apt update
sudo apt install ward
```

## Fedora and RHEL

```bash
sudo curl -fsSL -o /etc/yum.repos.d/ward.repo https://ward-ai-hq.github.io/linux-packages/ward.repo
sudo dnf install ward
```

`dnf` shows the fingerprint of the signing key the first time. It must be:

```text
4D768A05B5E9232DE06BCCBE1DF3AAF6150B9061
```

`apt upgrade` and `dnf upgrade` then update Ward. The repositories hold only the latest published version;
older packages are in the [releases](https://github.com/RicardoRB/ward-ai/releases).

## Publish a release

Run the **Publish** workflow with the version, after the release has its `.deb` and `.rpm` files:

```bash
gh workflow run publish.yml --repo ward-ai-hq/linux-packages -f version=0.14.0
```

It downloads the packages, checks their SHA-256, signs the indexes with the `GPG_PRIVATE_KEY` secret of the
`github-pages` environment, installs Ward from the result on four distributions, and deploys it to GitHub Pages.
`ward.asc` is the public key. The build stops if the secret holds another one, because every user would have to
trust the new key by hand.
