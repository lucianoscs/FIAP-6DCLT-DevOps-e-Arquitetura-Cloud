import json
import logging

logger = logging.getLogger()
logger.setLevel(logging.INFO)


def lambda_handler(event, context):
    pedido = event if isinstance(event, dict) else {}
    logger.info("NOVO PEDIDO RECEBIDO: %s", json.dumps(pedido, ensure_ascii=False))
    logger.info("[SIMULACAO] Cozinha notificada - pedido %s", pedido.get("pedido_id", "sem-id"))
    return {
        "statusCode": 200,
        "body": json.dumps({"mensagem": "Pedido processado com sucesso!"})
    }
