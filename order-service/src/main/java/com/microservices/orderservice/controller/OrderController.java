package com.microservices.orderservice.controller;

import com.microservices.orderservice.model.Order;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

@RestController
@RequestMapping("/api/orders")
@CrossOrigin(origins = "*")
public class OrderController {

    private List<Order> orders = new ArrayList<>();

    public OrderController() {
        // Initialize with sample data
        orders.add(new Order("user1", "product1", 2, 1999.98));
        orders.add(new Order("user2", "product2", 1, 699.99));
    }

    @GetMapping("/health")
    public ResponseEntity<?> healthCheck() {
        return ResponseEntity.ok().body("{\"status\": \"UP\", \"service\": \"order-service\"}");
    }

    @GetMapping
    public ResponseEntity<List<Order>> getAllOrders() {
        return ResponseEntity.ok(orders);
    }

    @GetMapping("/{id}")
    public ResponseEntity<Order> getOrderById(@PathVariable String id) {
        Optional<Order> order = orders.stream()
                .filter(o -> o.getId().equals(id))
                .findFirst();
        
        return order.map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<Order> createOrder(@RequestBody Order order) {
        if (order.getUserId() == null || order.getProductId() == null || order.getQuantity() <= 0) {
            return ResponseEntity.badRequest().build();
        }
        
        Order newOrder = new Order(
            order.getUserId(),
            order.getProductId(),
            order.getQuantity(),
            order.getTotalAmount()
        );
        
        orders.add(newOrder);
        return ResponseEntity.status(HttpStatus.CREATED).body(newOrder);
    }

    @PutMapping("/{id}")
    public ResponseEntity<Order> updateOrder(@PathVariable String id, @RequestBody Order orderUpdate) {
        Optional<Order> orderOpt = orders.stream()
                .filter(o -> o.getId().equals(id))
                .findFirst();
        
        if (orderOpt.isPresent()) {
            Order order = orderOpt.get();
            if (orderUpdate.getStatus() != null) {
                order.setStatus(orderUpdate.getStatus());
            }
            if (orderUpdate.getQuantity() > 0) {
                order.setQuantity(orderUpdate.getQuantity());
            }
            if (orderUpdate.getTotalAmount() > 0) {
                order.setTotalAmount(orderUpdate.getTotalAmount());
            }
            
            return ResponseEntity.ok(order);
        }
        
        return ResponseEntity.notFound().build();
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteOrder(@PathVariable String id) {
        boolean removed = orders.removeIf(order -> order.getId().equals(id));
        return removed ? ResponseEntity.noContent().build() : ResponseEntity.notFound().build();
    }
}
