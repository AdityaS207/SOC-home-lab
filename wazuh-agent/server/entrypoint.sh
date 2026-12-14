#!/bin/bash
set -euo pipefail

: "${WAZUH_MANAGER:?WAZUH_MANAGER must be set to the manager hostname or IP}"
WAZUH_AGENT_NAME="${WAZUH_AGENT_NAME:-$(hostname)}"

chown -R root:wazuh /var/ossec/etc
sed -i "s|MANAGER_IP|${WAZUH_MANAGER}|g" /var/ossec/etc/ossec.conf
if ! grep -Fq '<location>/var/log/apache2/access.log</location>' /var/ossec/etc/ossec.conf; then
    sed -i '/<\/ossec_config>/i\
  <localfile>\
    <log_format>apache</log_format>\
    <location>/var/log/apache2/access.log</location>\
  </localfile>\
  <localfile>\
    <log_format>apache</log_format>\
    <location>/var/log/apache2/error.log</location>\
  </localfile>' /var/ossec/etc/ossec.conf
fi
if ! grep -Fq '<location>/var/log/auth.log</location>' /var/ossec/etc/ossec.conf; then
    sed -i '/<\/ossec_config>/i\
  <localfile>\
    <log_format>syslog</log_format>\
    <location>/var/log/auth.log</location>\
  </localfile>' /var/ossec/etc/ossec.conf
fi
touch /var/log/auth.log
rsyslogd
/usr/sbin/sshd

if [ ! -s /var/ossec/etc/client.keys ]; then
    /var/ossec/bin/agent-auth -m "$WAZUH_MANAGER" -A "$WAZUH_AGENT_NAME"
fi

/var/ossec/bin/wazuh-control start
tail -F /var/log/auth.log /var/ossec/logs/ossec.log /var/log/apache2/access.log /var/log/apache2/error.log &
exec /usr/local/bin/apache2-foreground
