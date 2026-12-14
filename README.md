# SOC Home Lab

A local Security Operations Center (SOC) environment built for hands-on cybersecurity learning, security monitoring, threat detection, and incident investigation.

## About This Project

This project aims to build a local SOC Home Lab environment to practice and develop practical SOC Analyst skills without relying on a cloud-based infrastructure.

The lab uses **Wazuh** as its primary security monitoring and detection platform. It provides a practical environment for monitoring security events, analyzing logs, detecting suspicious activities, and investigating potential threats.

One of the main objectives of this project is to develop and customize **Wazuh detection rules** to identify specific attack patterns, suspicious behavior, and security events. These custom rules can be tested, improved, and reused within the Wazuh environment.

## Objectives

- Build and manage a local SOC environment.
- Practice security monitoring and log analysis.
- Understand threat detection and incident investigation workflows.
- Develop and customize Wazuh detection rules.
- Simulate security events and analyze their generated alerts.
- Gain hands-on experience with security tools and infrastructure.

## Technologies & Tools

- **Wazuh 4.14.6** – Security monitoring and threat detection.
- **Docker & Docker Compose** – Containerized lab deployment.
- **Linux** – System administration and log analysis.
- **Custom Wazuh Rules** – Detection logic for identifying suspicious activities.

## Project Scope

This repository contains the configurations, deployment files, custom detection rules, and documentation developed throughout the SOC Home Lab project.

The environment is designed for local experimentation, continuous learning, and practical cybersecurity skill development.

## Requirements

- Docker Engine with Docker Compose v2 (`docker compose`), running and accessible to your user.
- At least 4 GB of memory available to Docker; 8 GB or more is recommended.
- `vm.max_map_count` set to at least `262144` in the Linux environment running Docker.
- The lab ports must be available: `443`, `9200`, `1514`, `1515`, `514/udp`, `55000`, and `4280`.

### Windows

Use Docker Desktop with the WSL 2 backend, install a Linux distribution such as Ubuntu, and enable Docker Desktop's WSL integration for it. Run the commands below from the WSL terminal, not PowerShell. Clone the repository inside the WSL filesystem (for example, under `~/projects`) for better file and Docker performance.

### Linux

Install Docker Engine and the Docker Compose v2 plugin, then run the commands below from a terminal with permission to use Docker. If `up.sh` reports that `vm.max_map_count` is too low, run:

```bash
sudo sysctl -w vm.max_map_count=262144
```

This setting may need to be reapplied after a host restart.

## Starting the Lab

Clone the repository, change into its root directory, then run:

```bash
git clone https://github.com/AdityaS207/SOC-home-lab.git
cd SOC-home-lab
bash up.sh
```

The script generates Wazuh certificates if needed, starts the Wazuh manager/indexer/dashboard, waits for the manager and agent container, then starts the attacker container. The agent connects to both `wazuh-network` and the isolated `attack-network`; the attacker is connected only to `attack-network`. The attacker network is internal, so the attacker container cannot access the internet. Wazuh's published ports are bound to localhost, so they are not available to other computers on your LAN. Once the dashboard is ready, open [https://localhost](https://localhost). The browser may show a certificate warning because the lab uses locally generated certificates.

The Wazuh agent target also runs DVWA and collects its Apache access and error logs. Open [http://localhost:4280](http://localhost:4280) from the lab host, then use DVWA's **Setup / Reset DB** page and sign in with the default `admin` / `password` credentials. Select a low security level in DVWA when you want to exercise its vulnerable features. The attacker container can reach the same target at `http://server-target`. DVWA is intentionally vulnerable; keep it confined to this local lab and do not expose port `4280` to a public or untrusted network.

To stop the lab without deleting its persistent volumes, run:

```bash
bash down.sh
```

## Troubleshooting

If Bash reports `$'\r': command not found`, `unexpected token`, or similar line-ending errors, normalize the scripts once from Linux, WSL, or Git Bash:

```bash
sed -i 's/\r$//' up.sh down.sh
```

This command is safe to run even when the scripts already use LF endings. The repository configures Git to check out `.sh` files with LF endings for future clones.

Check that Docker is running and accessible:

```bash
docker info
docker compose version
```

If a service does not start, inspect its logs from the repository root:

```bash
docker compose -f wazuh-docker/single-node/docker-compose.yml ps
docker compose -f wazuh-docker/single-node/docker-compose.yml logs --tail=100
docker compose -f wazuh-agent/docker-compose.yml logs --tail=100
docker compose -f attacker/docker-compose.yml logs --tail=100
```

If Docker reports that a port is already allocated, stop the other application using that port or change the corresponding host port mapping in the Compose file. `bash down.sh` removes the lab containers but keeps their data volumes; avoid `docker compose down -v` unless you intentionally want to delete that data.

## Credits & References

This project uses the official Wazuh Docker repository as the foundation for its deployment.

- [Wazuh Docker Repository – v4.14.6](https://github.com/wazuh/wazuh-docker/tree/v4.14.6)
- [Wazuh Documentation](https://documentation.wazuh.com/current/)

---

**Status:** In Development

**Purpose:** Personal Learning & Cybersecurity Lab