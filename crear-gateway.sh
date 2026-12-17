#!/bin/bash
# Recrea las rutas del API Gateway del backend (pedidos360-api):
# una ruta por endpoint, apuntando DIRECTO a cada microservicio (sin {proxy+} y sin nginx).
# Mantiene el mismo API, el mismo autorizador y el mismo CORS: no cambia ninguna URL.
set -uo pipefail
source ~/pedidos360.env
export AWS_PAGER=""
export AWS_DEFAULT_REGION=us-east-1

declare -A PUERTO=( [productos]=8081 [carrito]=8082 [entrada]=8083 [orders]=8084 \
                    [notificaciones]=8085 [facturacion]=8086 [pago]=8087 [analytics]=8088 [cupones]=8089 )

# Servicios que comparten instancia: nombre (tag Name) de la instancia donde corren
declare -A INSTANCIA=( [facturacion]=notificaciones )

ip_de() {
  aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=$1" "Name=instance-state-name,Values=running" \
    --query 'Reservations[].Instances[].PublicIpAddress' --output text
}

echo "== IPs publicas actuales =="
declare -A IP
for s in "${!PUERTO[@]}"; do
  IP[$s]=$(ip_de "${INSTANCIA[$s]:-$s}")
  if [[ -z "${IP[$s]}" || "${IP[$s]}" == "None" ]]; then
    echo "ERROR: no encuentro la IP de '$s' (esta la instancia encendida?)"
    exit 1
  fi
  echo "  $s -> ${IP[$s]}"
done

echo "== Abriendo los puertos 8081-8089 (el API Gateway entra por IP publica) =="
aws ec2 authorize-security-group-ingress --group-id "$SG_ID" \
  --ip-permissions "IpProtocol=tcp,FromPort=8081,ToPort=8089,IpRanges=[{CidrIp=0.0.0.0/0,Description=API-Gateway}]" \
  > /dev/null 2>&1 || echo "  (la regla ya existia)"

echo "== Borrando rutas e integraciones anteriores =="
for R in $(aws apigatewayv2 get-routes --api-id "$API_ID" --query 'Items[].RouteId' --output text); do
  aws apigatewayv2 delete-route --api-id "$API_ID" --route-id "$R"
done
for I in $(aws apigatewayv2 get-integrations --api-id "$API_ID" --query 'Items[].IntegrationId' --output text); do
  aws apigatewayv2 delete-integration --api-id "$API_ID" --integration-id "$I"
done

echo "== CORS (agrega PATCH para desactivar cupones) =="
cat > /tmp/cors.json <<JSON
{
  "AllowOrigins": ["https://$FRONT_ID.execute-api.us-east-1.amazonaws.com", "http://localhost:4200"],
  "AllowHeaders": ["authorization", "content-type", "x-amz-date", "x-api-key", "x-amz-security-token"],
  "AllowMethods": ["GET", "POST", "PUT", "DELETE", "PATCH", "OPTIONS"],
  "MaxAge": 0
}
JSON
aws apigatewayv2 update-api --api-id "$API_ID" --cors-configuration file:///tmp/cors.json > /dev/null

echo "== Creando una ruta por endpoint =="
# METODO|RUTA|SERVICIO|ACCESO   (jwt = exige token de Microsoft, pub = publica)
while IFS='|' read -r METODO RUTA SERVICIO ACCESO; do
  [[ -z "$METODO" || "$METODO" == \#* ]] && continue
  URI="http://${IP[$SERVICIO]}:${PUERTO[$SERVICIO]}${RUTA}"
  INT=$(aws apigatewayv2 create-integration --api-id "$API_ID" \
        --integration-type HTTP_PROXY --integration-method "$METODO" \
        --integration-uri "$URI" --payload-format-version 1.0 \
        --query IntegrationId --output text)
  if [[ "$ACCESO" == "jwt" ]]; then
    aws apigatewayv2 create-route --api-id "$API_ID" --route-key "$METODO $RUTA" \
      --target "integrations/$INT" --authorization-type JWT --authorizer-id "$AUTH_ID" > /dev/null
  else
    aws apigatewayv2 create-route --api-id "$API_ID" --route-key "$METODO $RUTA" \
      --target "integrations/$INT" --authorization-type NONE > /dev/null
  fi
  echo "  OK  $METODO $RUTA -> $SERVICIO ($ACCESO)"
done <<'TABLA'
# --- productos ---
GET|/api/productos|productos|pub
GET|/api/productos/{id}|productos|pub
POST|/api/productos/{id}/vista|productos|pub
POST|/api/productos|productos|jwt
PUT|/api/productos/{id}|productos|jwt
DELETE|/api/productos/{id}|productos|jwt
# --- carrito ---
GET|/api/carrito/usuario/{usuarioId}|carrito|jwt
POST|/api/carrito|carrito|jwt
POST|/api/carrito/interaccion|carrito|jwt
DELETE|/api/carrito/{id}|carrito|jwt
DELETE|/api/carrito/usuario/{usuarioId}|carrito|jwt
# --- login (perfil) ---
GET|/api/profile/me|entrada|jwt
# --- ordenes ---
GET|/api/ordenes|orders|jwt
GET|/api/ordenes/{id}|orders|jwt
GET|/api/ordenes/mis-ordenes|orders|jwt
GET|/api/ordenes/usuario/{usuarioId}|orders|jwt
POST|/api/ordenes|orders|jwt
# --- notificaciones ---
GET|/api/notificaciones|notificaciones|jwt
POST|/api/notificaciones/test|notificaciones|jwt
# --- facturas ---
GET|/api/facturas|facturacion|jwt
GET|/api/facturas/{id}|facturacion|jwt
GET|/api/facturas/orden/{ordenId}|facturacion|jwt
GET|/api/facturas/usuario/{usuarioId}|facturacion|jwt
# --- pagos ---
POST|/api/pagos/simulado|pago|jwt
GET|/api/pagos|pago|jwt
GET|/api/pagos/mis-pagos|pago|jwt
GET|/api/pagos/orden/{ordenId}|pago|jwt
GET|/api/pagos/alertas|pago|jwt
POST|/api/pagos/webpay/iniciar|pago|jwt
GET|/api/pagos/webpay/retorno|pago|pub
POST|/api/pagos/webpay/retorno|pago|pub
# --- cupones ---
POST|/api/cupones|cupones|jwt
GET|/api/cupones|cupones|jwt
GET|/api/cupones/{id}|cupones|jwt
GET|/api/cupones/validar/{codigo}|cupones|jwt
POST|/api/cupones/calcular|cupones|jwt
POST|/api/cupones/aplicar|cupones|jwt
PATCH|/api/cupones/{id}/desactivar|cupones|jwt
# --- analytics ---
GET|/api/analytics/recomendaciones|analytics|pub
GET|/api/analytics/metricas|analytics|pub
TABLA

echo
echo "== Resultado =="
aws apigatewayv2 get-routes --api-id "$API_ID" --query 'length(Items)' --output text | sed 's/^/rutas creadas: /'
echo "URL del backend: $BACK_URL"
