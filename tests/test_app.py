import pytest
from app.main import app

@pytest.fixture
def client():
    app.config['TESTING'] = True
    with app.test_client() as client:
        yield client

def test_hello(client):
    response = client.get('/')
    assert response.status_code == 200
    assert response.json == {"message": "Hello, World!"}

def test_health(client):
    response = client.get('/health')
    assert response.status_code == 200
    assert response.json == {"status": "ok"}

def test_get_users_empty(client):
    response = client.get('/api/users')
    assert response.status_code == 200
    assert response.json == {"users": []}

def test_create_user_success(client):
    response = client.post('/api/users', json={"name": "Test User"})
    assert response.status_code == 201
    assert response.json["name"] == "Test User"

def test_create_user_validation_error(client):
    response = client.post('/api/users', json={})
    assert response.status_code == 400
    assert "error" in response.json