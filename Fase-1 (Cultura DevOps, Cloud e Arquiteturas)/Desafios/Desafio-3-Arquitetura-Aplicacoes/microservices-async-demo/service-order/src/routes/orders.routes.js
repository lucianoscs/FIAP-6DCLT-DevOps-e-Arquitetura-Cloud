const { Router } = require('express');
const controller = require('../controllers/orders.controller');

const router = Router();
router.post('/orders', controller.createOrder);
router.get('/orders', controller.listOrders);
router.get('/orders/:id', controller.getOrder);

module.exports = router;
