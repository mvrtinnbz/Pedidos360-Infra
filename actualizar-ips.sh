#!/bin/bash
# Ejecutar cada vez que se prenda el lab: las IPs publicas cambian al apagar/encender las instancias.
# Actualiza el destino de cada ruta del API Gateway con la IP publica actual de su servicio.
set -uo pipefail
source ~/pedidos360.env
export AWS_PAGER=""
export AWS_DEFAULT_REGION=us-east-1

declare -A NOMBRE=( [8081]=productos [8082]=carrito [8083]=entrada [8084]=orders \
                    [8085]=notificaciones [8086]=notificaciones [8087]=pago [8088]=analytics [8089]=cupones )

declare -A IP
for p in "${!NOMBRE[@]}"; do
  IP[$p]=$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=${NOMBRE[$p]}" "Name=instance-state-name,Values=running" \
    --query 'Reservations[].Instances[].PublicIpAddress' --output text)
  if [[ -z "${IP[$p]}" || "${IP[$p]}" == "None" ]]; then
    echo "ERROR: '${NOMBRE[$p]}' no esta encendida. Enciende las instancias y espera 1 minuto."
    exit 1
  fi
done

cambios=0
while read -r ID URI; do
  PUERTO=$(echo "$URI" | sed -E 's#http://[^:]+:([0-9]+)/.*#\1#')
  RUTA=$(echo "$URI" | sed -E 's#http://[^/]+(/.*)#\1#')
  NUEVA="http://${IP[$PUERTO]}:${PUERTO}${RUTA}"
  if [[ "$URI" != "$NUEVA" ]]; then
    aws apigatewayv2 update-integration --api-id "$API_ID" --integration-id "$ID" \
      --integration-uri "$NUEVA" > /dev/null
    cambios=$((cambios+1))
  fi
done < <(aws apigatewayv2 get-integrations --api-id "$API_ID" --query 'Items[].[IntegrationId,IntegrationUri]' --output text)

echo "Integraciones actualizadas: $cambios"
echo "Dashboard (directo, http): http://${IP[8088]}:8088/dashboard.html"
