-- ═══════════════════════════════════════════════════════════════════
-- SnippetVault — Seed Data (40 snippets)
-- Run this in Supabase SQL Editor AFTER applying fix-rls-recursion.sql
-- Only needs fix-rls-recursion.sql ONCE — this seed can be re-run anytime
-- Automatically picks up existing users from auth.users
-- ═══════════════════════════════════════════════════════════════════

DO $$
DECLARE
  user_a uuid;
  user_b uuid;
  t_react uuid; t_hooks uuid; t_util uuid; t_api uuid;
  t_auth uuid; t_css uuid; t_db uuid; t_cli uuid;
  t_algo uuid; t_testing uuid; t_devops uuid; t_frontend uuid;
  s uuid;
  snip_ids uuid[] := '{}';
  user_count int;
BEGIN

  -- Auto-detect users from auth.users
  SELECT count(*) INTO user_count FROM auth.users;
  IF user_count = 0 THEN
    RAISE EXCEPTION 'No users found in auth.users. Sign up at least one user first.';
  END IF;

  SELECT id INTO user_a FROM auth.users ORDER BY created_at ASC LIMIT 1;
  IF user_count >= 2 THEN
    SELECT id INTO user_b FROM auth.users ORDER BY created_at ASC OFFSET 1 LIMIT 1;
  ELSE
    user_b := user_a;
  END IF;

  RAISE NOTICE 'Seeding with user_a = %, user_b = %', user_a, user_b;

  -- ─── Ensure profiles exist ─────────────────────────────────────
  INSERT INTO profiles (id, username, display_name)
  SELECT u.id,
         COALESCE(u.raw_user_meta_data ->> 'username', REPLACE(u.email, '@', '_')),
         COALESCE(u.raw_user_meta_data ->> 'display_name', u.email)
  FROM auth.users u
  WHERE u.id IN (user_a, user_b)
  ON CONFLICT (id) DO NOTHING;

  -- ─── Tags ──────────────────────────────────────────────────────
  INSERT INTO tags (name) VALUES ('react')    ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_react;
  INSERT INTO tags (name) VALUES ('hooks')    ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_hooks;
  INSERT INTO tags (name) VALUES ('utility')  ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_util;
  INSERT INTO tags (name) VALUES ('api')      ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_api;
  INSERT INTO tags (name) VALUES ('auth')     ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_auth;
  INSERT INTO tags (name) VALUES ('css')      ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_css;
  INSERT INTO tags (name) VALUES ('database') ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_db;
  INSERT INTO tags (name) VALUES ('cli')      ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_cli;
  INSERT INTO tags (name) VALUES ('algorithm') ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_algo;
  INSERT INTO tags (name) VALUES ('testing')  ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_testing;
  INSERT INTO tags (name) VALUES ('devops')   ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_devops;
  INSERT INTO tags (name) VALUES ('frontend') ON CONFLICT (name) DO UPDATE SET name = EXCLUDED.name RETURNING id INTO t_frontend;

  -- ═════════════════════════════════════════════════════════════════
  -- 40 SNIPPETS
  -- ═════════════════════════════════════════════════════════════════

  -- 1 ─ typescript, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'React useDebounce Hook', 'typescript',
    'Custom hook for debouncing values in React',
    'import { useState, useEffect } from "react";

function useDebounce<T>(value: T, delay: number): T {
  const [debouncedValue, setDebouncedValue] = useState(value);
  useEffect(() => {
    const timer = setTimeout(() => setDebouncedValue(value), delay);
    return () => clearTimeout(timer);
  }, [value, delay]);
  return debouncedValue;
}

export default useDebounce;', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_react), (s, t_hooks);

  -- 2 ─ typescript, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Express Auth Middleware', 'typescript',
    'JWT authentication middleware for Express.js',
    'import { Request, Response, NextFunction } from "express";
import jwt from "jsonwebtoken";

export function authMiddleware(req: Request, res: Response, next: NextFunction) {
  const token = req.headers.authorization?.split(" ")[1];
  if (!token) return res.status(401).json({ error: "No token" });
  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET!);
    (req as any).user = decoded;
    next();
  } catch {
    res.status(401).json({ error: "Invalid token" });
  }
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_api), (s, t_auth);

  -- 3 ─ python, user_a, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Database Connection Pool', 'python',
    'PostgreSQL connection pool with psycopg2',
    'import psycopg2
from psycopg2 import pool

class Database:
    _pool = None

    @classmethod
    def initialize(cls, minconn=1, maxconn=10):
        cls._pool = pool.ThreadedConnectionPool(minconn, maxconn,
            host="localhost", database="mydb",
            user="postgres", password="secret")

    @classmethod
    def get_connection(cls):
        return cls._pool.getconn()

    @classmethod
    def return_connection(cls, conn):
        cls._pool.putconn(conn)', false) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_db), (s, t_util);

  -- 4 ─ html, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Tailwind CSS Grid Layout', 'html',
    'Responsive grid layout with Tailwind CSS',
    '<div class="grid grid-cols-1 gap-4 md:grid-cols-2 lg:grid-cols-3">
  <div class="rounded-lg border p-4 shadow-sm">
    <h3 class="font-semibold">Card 1</h3>
    <p class="text-gray-600">Description here</p>
  </div>
  <div class="rounded-lg border p-4 shadow-sm">
    <h3 class="font-semibold">Card 2</h3>
    <p class="text-gray-600">Description here</p>
  </div>
</div>', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_css), (s, t_frontend);

  -- 5 ─ bash, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Bash Script Template', 'bash',
    'Reusable bash template with error handling',
    '#!/bin/bash
set -euo pipefail

log_info()  { echo "[INFO]  $1"; }
log_error() { echo "[ERROR] $1" >&2; }

trap ''log_error "Failed on line $LINENO"'' ERR

main() {
  log_info "Starting..."
  # your code here
  log_info "Done!"
}
main "$@"', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_cli), (s, t_util);

  -- 6 ─ sql, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Recursive CTE Example', 'sql',
    'Recursive CTE for hierarchical data',
    'WITH RECURSIVE category_tree AS (
  SELECT id, name, parent_id, 0 AS depth
  FROM categories WHERE parent_id IS NULL
  UNION ALL
  SELECT c.id, c.name, c.parent_id, ct.depth + 1
  FROM categories c
  JOIN category_tree ct ON c.parent_id = ct.id
)
SELECT id, REPEAT(''  '', depth) || name AS indented, depth
FROM category_tree ORDER BY depth, name;', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_db);

  -- 7 ─ go, user_b, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Go HTTP Client with Retry', 'go',
    'HTTP client with exponential backoff',
    'package httpclient

import (
  "fmt"; "math"; "net/http"; "time"
)

func RequestWithRetry(url string, max int) (*http.Response, error) {
  for i := 0; i < max; i++ {
    resp, err := http.Get(url)
    if err == nil && resp.StatusCode < 500 { return resp, nil }
    time.Sleep(time.Duration(math.Pow(2, float64(i))) * time.Second)
  }
  return nil, fmt.Errorf("failed after %d retries", max)
}', false) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_api);

  -- 8 ─ typescript, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'React useFetch Hook', 'typescript',
    'Data fetching hook with loading and error states',
    'import { useState, useEffect } from "react";

function useFetch<T>(url: string) {
  const [data, setData] = useState<T | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const ctrl = new AbortController();
    fetch(url, { signal: ctrl.signal })
      .then(r => r.json()).then(setData)
      .catch(e => { if (e.name !== "AbortError") setError(e.message); })
      .finally(() => setLoading(false));
    return () => ctrl.abort();
  }, [url]);

  return { data, loading, error };
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_react), (s, t_hooks), (s, t_api);

  -- 9 ─ javascript, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Array Chunk Utility', 'javascript',
    'Split an array into chunks of a given size',
    'function chunk(arr, size) {
  const result = [];
  for (let i = 0; i < arr.length; i += size) {
    result.push(arr.slice(i, i + size));
  }
  return result;
}

// Usage
chunk([1,2,3,4,5,6,7], 3);
// => [[1,2,3],[4,5,6],[7]]', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_util), (s, t_algo);

  -- 10 ─ javascript, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Deep Clone Object', 'javascript',
    'Deep clone any JavaScript object using structuredClone',
    'function deepClone(obj) {
  return structuredClone(obj);
}

// Fallback for older environments
function deepCloneFallback(obj) {
  if (obj === null || typeof obj !== "object") return obj;
  const clone = Array.isArray(obj) ? [] : {};
  for (const key in obj) {
    if (Object.hasOwn(obj, key)) {
      clone[key] = deepCloneFallback(obj[key]);
    }
  }
  return clone;
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_util);

  -- 11 ─ typescript, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Zod Schema Validation', 'typescript',
    'Type-safe form validation with Zod',
    'import { z } from "zod";

const UserSchema = z.object({
  name: z.string().min(2, "Name too short"),
  email: z.string().email("Invalid email"),
  age: z.number().min(18, "Must be 18+").optional(),
});

type User = z.infer<typeof UserSchema>;

function validateUser(input: unknown): User {
  return UserSchema.parse(input);
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_util), (s, t_frontend);

  -- 12 ─ python, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Python Decorator Timer', 'python',
    'Decorator to measure function execution time',
    'import time
import functools

def timer(func):
    @functools.wraps(func)
    def wrapper(*args, **kwargs):
        start = time.perf_counter()
        result = func(*args, **kwargs)
        elapsed = time.perf_counter() - start
        print(f"{func.__name__} took {elapsed:.4f}s")
        return result
    return wrapper

@timer
def slow_function():
    time.sleep(1)
    return "done"', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_util), (s, t_testing);

  -- 13 ─ python, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'FastAPI CRUD Endpoint', 'python',
    'Basic CRUD endpoint with FastAPI and Pydantic',
    'from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

app = FastAPI()
items: dict[int, dict] = {}

class Item(BaseModel):
    name: str
    price: float

@app.post("/items/{item_id}")
def create_item(item_id: int, item: Item):
    if item_id in items:
        raise HTTPException(400, "Item exists")
    items[item_id] = item.model_dump()
    return items[item_id]

@app.get("/items/{item_id}")
def read_item(item_id: int):
    if item_id not in items:
        raise HTTPException(404, "Not found")
    return items[item_id]', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_api);

  -- 14 ─ rust, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Rust Error Handling', 'rust',
    'Custom error type with thiserror',
    'use thiserror::Error;

#[derive(Error, Debug)]
pub enum AppError {
    #[error("not found: {0}")]
    NotFound(String),
    #[error("unauthorized")]
    Unauthorized,
    #[error("internal error")]
    Internal(#[from] anyhow::Error),
}

fn find_user(id: u64) -> Result<String, AppError> {
    if id == 0 {
        Err(AppError::NotFound("user 0".into()))
    } else {
        Ok(format!("user_{}", id))
    }
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_util);

  -- 15 ─ rust, user_a, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Rust Async File Reader', 'rust',
    'Read file contents asynchronously with tokio',
    'use tokio::fs;

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let contents = fs::read_to_string("config.toml").await?;
    println!("File contents:\n{}", contents);

    let lines: Vec<&str> = contents.lines().collect();
    println!("Total lines: {}", lines.len());

    Ok(())
}', false) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_cli), (s, t_util);

  -- 16 ─ go, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Go Worker Pool', 'go',
    'Concurrent worker pool pattern in Go',
    'package main

import (
  "fmt"; "sync"
)

func worker(id int, jobs <-chan int, results chan<- int, wg *sync.WaitGroup) {
  defer wg.Done()
  for j := range jobs {
    fmt.Printf("Worker %d processing job %d\n", id, j)
    results <- j * 2
  }
}

func main() {
  jobs := make(chan int, 100)
  results := make(chan int, 100)
  var wg sync.WaitGroup

  for w := 1; w <= 3; w++ {
    wg.Add(1)
    go worker(w, jobs, results, &wg)
  }

  for j := 1; j <= 9; j++ { jobs <- j }
  close(jobs)

  go func() { wg.Wait(); close(results) }()
  for r := range results { fmt.Println("Result:", r) }
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_algo);

  -- 17 ─ java, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Java Singleton Pattern', 'java',
    'Thread-safe singleton using enum',
    'public enum AppConfig {
    INSTANCE;

    private String dbUrl;
    private int maxConnections;

    AppConfig() {
        this.dbUrl = "jdbc:postgresql://localhost/mydb";
        this.maxConnections = 10;
    }

    public String getDbUrl() { return dbUrl; }
    public int getMaxConnections() { return maxConnections; }
}

// Usage: AppConfig.INSTANCE.getDbUrl()', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_util);

  -- 18 ─ java, user_a, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Java Stream Operations', 'java',
    'Common Java Stream API operations',
    'import java.util.*;
import java.util.stream.*;

public class StreamExamples {
    public static void main(String[] args) {
        List<String> names = List.of("Alice", "Bob", "Charlie", "David", "Eve");

        // Filter and map
        List<String> result = names.stream()
            .filter(n -> n.length() > 3)
            .map(String::toUpperCase)
            .sorted()
            .collect(Collectors.toList());

        // Group by length
        Map<Integer, List<String>> grouped = names.stream()
            .collect(Collectors.groupingBy(String::length));

        System.out.println(result);
        System.out.println(grouped);
    }
}', false) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_algo), (s, t_util);

  -- 19 ─ c, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'C Linked List', 'c',
    'Simple singly linked list implementation',
    '#include <stdio.h>
#include <stdlib.h>

typedef struct Node {
    int data;
    struct Node* next;
} Node;

Node* create_node(int data) {
    Node* node = malloc(sizeof(Node));
    node->data = data;
    node->next = NULL;
    return node;
}

void push(Node** head, int data) {
    Node* node = create_node(data);
    node->next = *head;
    *head = node;
}

void print_list(Node* head) {
    while (head) {
        printf("%d -> ", head->data);
        head = head->next;
    }
    printf("NULL\n");
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_algo);

  -- 20 ─ cpp, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'C++ Smart Pointer Usage', 'cpp',
    'Modern C++ smart pointer examples',
    '#include <memory>
#include <iostream>
#include <vector>

struct Widget {
    std::string name;
    Widget(std::string n) : name(std::move(n)) {
        std::cout << "Created " << name << "\n";
    }
    ~Widget() { std::cout << "Destroyed " << name << "\n"; }
};

int main() {
    auto w1 = std::make_unique<Widget>("Unique");
    auto w2 = std::make_shared<Widget>("Shared");

    std::vector<std::shared_ptr<Widget>> widgets;
    widgets.push_back(w2);
    widgets.push_back(std::make_shared<Widget>("Another"));

    std::cout << "w2 use count: " << w2.use_count() << "\n";
    return 0;
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_util);

  -- 21 ─ csharp, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'C# LINQ Queries', 'csharp',
    'Common LINQ operations for collections',
    'using System;
using System.Linq;
using System.Collections.Generic;

var products = new List<(string Name, decimal Price, string Category)>
{
    ("Laptop", 999.99m, "Electronics"),
    ("Book", 19.99m, "Education"),
    ("Phone", 699.99m, "Electronics"),
    ("Pen", 2.99m, "Office"),
};

var expensive = products
    .Where(p => p.Price > 100)
    .OrderByDescending(p => p.Price)
    .Select(p => new { p.Name, p.Price });

var byCategory = products
    .GroupBy(p => p.Category)
    .Select(g => new { Category = g.Key, Avg = g.Average(p => p.Price) });', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_util), (s, t_algo);

  -- 22 ─ ruby, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Ruby HTTP API Client', 'ruby',
    'Simple HTTP client using net/http',
    'require "net/http"
require "json"
require "uri"

class ApiClient
  def initialize(base_url)
    @base = URI(base_url)
  end

  def get(path)
    uri = URI.join(@base, path)
    response = Net::HTTP.get_response(uri)
    JSON.parse(response.body)
  end

  def post(path, body)
    uri = URI.join(@base, path)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == "https"
    req = Net::HTTP::Post.new(uri)
    req["Content-Type"] = "application/json"
    req.body = body.to_json
    JSON.parse(http.request(req).body)
  end
end', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_api);

  -- 23 ─ php, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'PHP PDO Database Helper', 'php',
    'PDO wrapper for safe database queries',
    '<?php
class DB {
    private static ?PDO $pdo = null;

    public static function connect(): PDO {
        if (self::$pdo === null) {
            self::$pdo = new PDO(
                "pgsql:host=localhost;dbname=mydb",
                "user", "pass",
                [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
            );
        }
        return self::$pdo;
    }

    public static function query(string $sql, array $params = []): array {
        $stmt = self::connect()->prepare($sql);
        $stmt->execute($params);
        return $stmt->fetchAll(PDO::FETCH_ASSOC);
    }
}

$users = DB::query("SELECT * FROM users WHERE active = ?", [true]);', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_db);

  -- 24 ─ swift, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Swift Async Network Request', 'swift',
    'Modern async/await networking in Swift',
    'import Foundation

struct User: Codable {
    let id: Int
    let name: String
    let email: String
}

func fetchUsers() async throws -> [User] {
    let url = URL(string: "https://api.example.com/users")!
    let (data, response) = try await URLSession.shared.data(from: url)

    guard let http = response as? HTTPURLResponse,
          http.statusCode == 200 else {
        throw URLError(.badServerResponse)
    }

    return try JSONDecoder().decode([User].self, from: data)
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_api);

  -- 25 ─ kotlin, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Kotlin Coroutines Example', 'kotlin',
    'Structured concurrency with Kotlin coroutines',
    'import kotlinx.coroutines.*

suspend fun fetchData(id: Int): String {
    delay(1000)
    return "Data for $id"
}

fun main() = runBlocking {
    val results = (1..5).map { id ->
        async(Dispatchers.IO) {
            fetchData(id)
        }
    }.awaitAll()

    results.forEach { println(it) }
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_api), (s, t_algo);

  -- 26 ─ css, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'CSS Glass Morphism Card', 'css',
    'Frosted glass effect card with CSS',
    '.glass-card {
  background: rgba(255, 255, 255, 0.15);
  backdrop-filter: blur(12px);
  -webkit-backdrop-filter: blur(12px);
  border-radius: 16px;
  border: 1px solid rgba(255, 255, 255, 0.2);
  padding: 2rem;
  box-shadow: 0 8px 32px rgba(0, 0, 0, 0.1);
}

.glass-card:hover {
  background: rgba(255, 255, 255, 0.25);
  transform: translateY(-2px);
  transition: all 0.3s ease;
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_css), (s, t_frontend);

  -- 27 ─ css, user_b, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'CSS Skeleton Loader', 'css',
    'Animated skeleton loading placeholder',
    '.skeleton {
  background: linear-gradient(90deg,
    #e0e0e0 25%, #f0f0f0 50%, #e0e0e0 75%);
  background-size: 200% 100%;
  animation: shimmer 1.5s infinite;
  border-radius: 4px;
}

@keyframes shimmer {
  0%   { background-position: 200% 0; }
  100% { background-position: -200% 0; }
}

.skeleton-text { height: 16px; margin-bottom: 8px; }
.skeleton-title { height: 24px; width: 60%; margin-bottom: 16px; }
.skeleton-avatar { width: 48px; height: 48px; border-radius: 50%; }', false) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_css), (s, t_frontend);

  -- 28 ─ sql, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'SQL Window Functions', 'sql',
    'Practical window function examples',
    'SELECT
  employee_id,
  department,
  salary,
  RANK() OVER (PARTITION BY department ORDER BY salary DESC) AS dept_rank,
  AVG(salary) OVER (PARTITION BY department) AS dept_avg,
  salary - AVG(salary) OVER (PARTITION BY department) AS diff_from_avg,
  SUM(salary) OVER (ORDER BY hire_date ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total
FROM employees
ORDER BY department, salary DESC;', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_db);

  -- 29 ─ json, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'VS Code Settings Template', 'json',
    'Opinionated VS Code settings for web development',
    '{
  "editor.fontSize": 14,
  "editor.tabSize": 2,
  "editor.formatOnSave": true,
  "editor.defaultFormatter": "esbenp.prettier-vscode",
  "editor.codeActionsOnSave": {
    "source.fixAll.eslint": "explicit"
  },
  "files.autoSave": "onFocusChange",
  "emmet.includeLanguages": { "javascript": "javascriptreact" },
  "typescript.preferences.importModuleSpecifier": "non-relative"
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_devops);

  -- 30 ─ yaml, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'GitHub Actions CI Pipeline', 'yaml',
    'CI/CD workflow for Node.js projects',
    'name: CI
on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: 20
          cache: npm
      - run: npm ci
      - run: npm run lint
      - run: npm test
      - run: npm run build', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_devops), (s, t_cli);

  -- 31 ─ yaml, user_b, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Docker Compose Full Stack', 'yaml',
    'Docker compose for app + db + redis',
    'version: "3.9"
services:
  app:
    build: .
    ports: ["3000:3000"]
    environment:
      DATABASE_URL: postgres://postgres:pass@db:5432/mydb
      REDIS_URL: redis://cache:6379
    depends_on: [db, cache]

  db:
    image: postgres:16-alpine
    environment:
      POSTGRES_PASSWORD: pass
      POSTGRES_DB: mydb
    volumes: [pgdata:/var/lib/postgresql/data]

  cache:
    image: redis:7-alpine

volumes:
  pgdata:', false) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_devops), (s, t_db);

  -- 32 ─ markdown, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'README Template', 'markdown',
    'Professional README template for open source projects',
    '# Project Name

> Short description of the project

## Features
- Feature one
- Feature two
- Feature three

## Getting Started

```bash
npm install
npm run dev
```

## Environment Variables
| Variable | Description |
|----------|------------|
| `DATABASE_URL` | PostgreSQL connection string |
| `API_KEY` | External API key |

## License
MIT', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_devops);

  -- 33 ─ typescript, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Next.js API Route Handler', 'typescript',
    'Type-safe API route with Next.js App Router',
    'import { NextRequest, NextResponse } from "next/server";

interface CreateItemBody {
  name: string;
  price: number;
}

export async function POST(request: NextRequest) {
  const body: CreateItemBody = await request.json();

  if (!body.name || body.price < 0) {
    return NextResponse.json(
      { error: "Invalid input" },
      { status: 400 }
    );
  }

  // Save to database...
  return NextResponse.json(
    { id: crypto.randomUUID(), ...body },
    { status: 201 }
  );
}

export async function GET() {
  return NextResponse.json({ items: [] });
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_api), (s, t_react);

  -- 34 ─ typescript, user_a, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Zustand Store with Persist', 'typescript',
    'Zustand state management with localStorage persistence',
    'import { create } from "zustand";
import { persist } from "zustand/middleware";

interface SettingsStore {
  theme: "light" | "dark";
  fontSize: number;
  setTheme: (t: "light" | "dark") => void;
  setFontSize: (s: number) => void;
  reset: () => void;
}

export const useSettings = create<SettingsStore>()(
  persist(
    (set) => ({
      theme: "dark",
      fontSize: 14,
      setTheme: (theme) => set({ theme }),
      setFontSize: (fontSize) => set({ fontSize }),
      reset: () => set({ theme: "dark", fontSize: 14 }),
    }),
    { name: "settings-storage" }
  )
);', false) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_react), (s, t_frontend);

  -- 35 ─ javascript, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Debounce and Throttle', 'javascript',
    'Classic debounce and throttle utility functions',
    'function debounce(fn, delay) {
  let timer;
  return function (...args) {
    clearTimeout(timer);
    timer = setTimeout(() => fn.apply(this, args), delay);
  };
}

function throttle(fn, limit) {
  let inThrottle = false;
  return function (...args) {
    if (!inThrottle) {
      fn.apply(this, args);
      inThrottle = true;
      setTimeout(() => (inThrottle = false), limit);
    }
  };
}

// Usage
const handleScroll = throttle(() => console.log("scrolled"), 200);
window.addEventListener("scroll", handleScroll);', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_util), (s, t_frontend);

  -- 36 ─ python, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Python Binary Search', 'python',
    'Iterative and recursive binary search implementations',
    'def binary_search(arr, target):
    lo, hi = 0, len(arr) - 1
    while lo <= hi:
        mid = (lo + hi) // 2
        if arr[mid] == target:
            return mid
        elif arr[mid] < target:
            lo = mid + 1
        else:
            hi = mid - 1
    return -1

def binary_search_recursive(arr, target, lo=0, hi=None):
    if hi is None:
        hi = len(arr) - 1
    if lo > hi:
        return -1
    mid = (lo + hi) // 2
    if arr[mid] == target:
        return mid
    elif arr[mid] < target:
        return binary_search_recursive(arr, target, mid + 1, hi)
    else:
        return binary_search_recursive(arr, target, lo, mid - 1)', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_algo);

  -- 37 ─ go, user_b, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'Go REST API with Chi', 'go',
    'Simple REST API using chi router',
    'package main

import (
  "encoding/json"
  "net/http"
  "github.com/go-chi/chi/v5"
  "github.com/go-chi/chi/v5/middleware"
)

type Item struct {
  ID   string `json:"id"`
  Name string `json:"name"`
}

func main() {
  r := chi.NewRouter()
  r.Use(middleware.Logger)
  r.Use(middleware.Recoverer)

  r.Get("/items", func(w http.ResponseWriter, r *http.Request) {
    items := []Item{{ID: "1", Name: "Widget"}}
    w.Header().Set("Content-Type", "application/json")
    json.NewEncoder(w).Encode(items)
  })

  http.ListenAndServe(":8080", r)
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_api);

  -- 38 ─ bash, user_a, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Git Cleanup Script', 'bash',
    'Delete merged local branches and prune remotes',
    '#!/bin/bash
set -euo pipefail

echo "Fetching and pruning..."
git fetch --prune

echo "Deleting merged local branches..."
git branch --merged main | grep -v "main\|master\|\*" | xargs -r git branch -d

echo "Local branches remaining:"
git branch

echo "Done!"', false) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_cli), (s, t_devops);

  -- 39 ─ typescript, user_b, private
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_b, 'React useLocalStorage Hook', 'typescript',
    'Persistent state hook backed by localStorage',
    'import { useState, useEffect } from "react";

function useLocalStorage<T>(key: string, initialValue: T) {
  const [value, setValue] = useState<T>(() => {
    if (typeof window === "undefined") return initialValue;
    try {
      const item = localStorage.getItem(key);
      return item ? JSON.parse(item) : initialValue;
    } catch {
      return initialValue;
    }
  });

  useEffect(() => {
    try {
      localStorage.setItem(key, JSON.stringify(value));
    } catch {
      console.warn("Failed to save to localStorage");
    }
  }, [key, value]);

  return [value, setValue] as const;
}

export default useLocalStorage;', false) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_react), (s, t_hooks);

  -- 40 ─ typescript, user_a, public
  INSERT INTO snippets (user_id, title, language, description, code, is_public)
  VALUES (user_a, 'Prisma Schema Example', 'typescript',
    'Prisma ORM model definitions with relations',
    '// This is a Prisma schema file
// prisma/schema.prisma

generator client {
  provider = "prisma-client-js"
}

datasource db {
  provider = "postgresql"
  url      = env("DATABASE_URL")
}

model User {
  id       String   @id @default(cuid())
  email    String   @unique
  name     String?
  posts    Post[]
  profile  Profile?
}

model Profile {
  id     String @id @default(cuid())
  bio    String?
  user   User   @relation(fields: [userId], references: [id])
  userId String @unique
}

model Post {
  id        String   @id @default(cuid())
  title     String
  content   String?
  published Boolean  @default(false)
  author    User     @relation(fields: [authorId], references: [id])
  authorId  String
  createdAt DateTime @default(now())
}', true) RETURNING id INTO s;
  snip_ids := snip_ids || s;
  INSERT INTO snippet_tags (snippet_id, tag_id) VALUES (s, t_db), (s, t_util);

  -- ─── Shares: cross-share some private snippets ─────────────────
  IF user_a <> user_b THEN
    -- Share snippet 3 (user_a private) with user_b
    INSERT INTO snippet_shares (snippet_id, shared_with)
    VALUES (snip_ids[3], user_b) ON CONFLICT DO NOTHING;
    -- Share snippet 7 (user_b private) with user_a
    INSERT INTO snippet_shares (snippet_id, shared_with)
    VALUES (snip_ids[7], user_a) ON CONFLICT DO NOTHING;
    -- Share snippet 15 (user_a private) with user_b
    INSERT INTO snippet_shares (snippet_id, shared_with)
    VALUES (snip_ids[15], user_b) ON CONFLICT DO NOTHING;
    -- Share snippet 31 (user_b private) with user_a
    INSERT INTO snippet_shares (snippet_id, shared_with)
    VALUES (snip_ids[31], user_a) ON CONFLICT DO NOTHING;
  END IF;

  RAISE NOTICE '✅ Seed complete: 40 snippets, 12 tags, shares created.';
END $$;
