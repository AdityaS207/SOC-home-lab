#!/bin/bash
set -euo pipefail

: "${WAZUH_MANAGER:?WAZUH_MANAGER must be set to the manager hostname or IP}"
WAZUH_AGENT_NAME="${WAZUH_AGENT_NAME:-$(hostname)}"

sed -i "s|MANAGER_IP|${WAZUH_MANAGER}|g" /var/ossec/etc/ossec.conf
touch /var/log/auth.log
rsyslogd
/usr/sbin/sshd

if [ ! -s /var/ossec/etc/client.keys ]; then
    /var/ossec/bin/agent-auth -m "$WAZUH_MANAGER" -A "$WAZUH_AGENT_NAME"
fi

/var/ossec/bin/wazuh-control start
exec tail -F /var/log/auth.log /var/ossec/logs/ossec.log
