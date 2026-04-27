from flask import Flask, jsonify, request
from flask_cors import CORS
import uuid
import datetime
import logging
import os

app = Flask(__name__)
CORS(app)

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# In-memory product storage
products = [
    {
        'id': str(uuid.uuid4()),
        'name': 'Laptop',
        'description': 'High-performance laptop',
        'price': 999.99,
        'stock': 50,
        'createdAt': datetime.datetime.now().isoformat()
    },
    {
        'id': str(uuid.uuid4()),
        'name': 'Smartphone',
        'description': 'Latest smartphone model',
        'price': 699.99,
        'stock': 100,
        'createdAt': datetime.datetime.now().isoformat()
    }
]

@app.route('/health', methods=['GET'])
def health_check():
    return jsonify({'status': 'UP', 'service': 'product-service'}), 200

@app.route('/products', methods=['GET'])
def get_products():
    logger.info('Fetching all products')
    return jsonify(products), 200

@app.route('/products/<product_id>', methods=['GET'])
def get_product(product_id):
    logger.info(f'Fetching product with ID: {product_id}')
    product = next((p for p in products if p['id'] == product_id), None)
    if not product:
        return jsonify({'error': 'Product not found'}), 404
    return jsonify(product), 200

@app.route('/products', methods=['POST'])
def create_product():
    logger.info('Creating new product')
    data = request.get_json()
    
    if not data or 'name' not in data or 'price' not in data:
        return jsonify({'error': 'Name and price are required'}), 400
    
    new_product = {
        'id': str(uuid.uuid4()),
        'name': data['name'],
        'description': data.get('description', ''),
        'price': data['price'],
        'stock': data.get('stock', 0),
        'createdAt': datetime.datetime.now().isoformat()
    }
    
    products.append(new_product)
    return jsonify(new_product), 201

@app.route('/products/<product_id>', methods=['PUT'])
def update_product(product_id):
    logger.info(f'Updating product with ID: {product_id}')
    data = request.get_json()
    
    product_index = next((i for i, p in enumerate(products) if p['id'] == product_id), None)
    if product_index is None:
        return jsonify({'error': 'Product not found'}), 404
    
    if 'name' in data:
        products[product_index]['name'] = data['name']
    if 'description' in data:
        products[product_index]['description'] = data['description']
    if 'price' in data:
        products[product_index]['price'] = data['price']
    if 'stock' in data:
        products[product_index]['stock'] = data['stock']
    
    return jsonify(products[product_index]), 200

@app.route('/products/<product_id>', methods=['DELETE'])
def delete_product(product_id):
    logger.info(f'Deleting product with ID: {product_id}')
    product_index = next((i for i, p in enumerate(products) if p['id'] == product_id), None)
    if product_index is None:
        return jsonify({'error': 'Product not found'}), 404
    
    products.pop(product_index)
    return '', 204

@app.errorhandler(500)
def internal_error(error):
    logger.error(f'Server error: {error}')
    return jsonify({'error': 'Internal server error'}), 500

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 3002))
    app.run(host='0.0.0.0', port=port, debug=True)
