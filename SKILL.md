---
name: integration-tools
description: >
  集成工具包 - REST/GraphQL API适配器、数据格式转换器、错误处理框架。
  核心功能：API调用、格式转换、错误恢复、批量处理。
  使用场景：API集成、数据处理、错误处理、ETL。
version: 1.0.0
metadata:
  openclaw:
    emoji: "🔌"
    homepage: https://github.com/wukai8289/integration-tools
    os:
      - macos
      - linux
    requires:
      bins: ["bash", "jq", "curl"]
---

# Integration Tools

集成工具包 - REST/GraphQL API适配器、数据格式转换器、错误处理框架。

## 核心理念

```
集成 = 连接 + 转换 + 恢复
目标：让API集成和数据处理更简单
```

## 能力矩阵

| 模块 | 功能 | 说明 |
|------|------|------|
| **API Adapter** | REST/GraphQL调用 | 快速调用外部API |
| **Data Converter** | 格式转换 | JSON/XML/CSV互转 |
| **Error Handler** | 错误处理 | 重试、熔断、fallback |

## 快速命令

### 1. API 调用
```bash
# REST API 调用
bash integration-tools/scripts/adapter.sh rest GET https://api.example.com/users

# POST 请求
bash integration-tools/scripts/adapter.sh rest POST https://api.example.com/users '{"name":"test"}'

# GraphQL 调用
bash integration-tools/scripts/adapter.sh graphql https://api.example.com/graphql "{users {id name}}"

# 批量处理
bash integration-tools/scripts/adapter.sh batch GET https://api.example.com/users '[{"id":1},{"id":2}]'

# Webhook
bash integration-tools/scripts/adapter.sh webhook https://hooks.example.com/event '{"status":"ok"}'
```

### 2. 数据转换
```bash
# JSON → CSV
bash integration-tools/scripts/convert.sh json2csv data.json

# CSV → JSON
bash integration-tools/scripts/convert.sh csv2json data.csv

# JSON → XML
bash integration-tools/scripts/convert.sh json2xml data.json

# JSON 美化
bash integration-tools/scripts/convert.sh beautify data.json

# JSON 压缩
bash integration-tools/scripts/convert.sh minify data.json

# JSON 验证
bash integration-tools/scripts/convert.sh validate data.json

# JSON 比较
bash integration-tools/scripts/convert.sh diff file1.json file2.json

# JSON 合并
bash integration-tools/scripts/convert.sh merge file1.json file2.json
```

### 3. 错误处理
```bash
# 错误捕获和建议
bash integration-tools/scripts/error-handler.sh catch "401"

# 带重试
bash integration-tools/scripts/error-handler.sh retry "curl api" 3 1

# 熔断器
bash integration-tools/scripts/error-handler.sh circuit status
bash integration-tools/scripts/error-handler.sh circuit open
bash integration-tools/scripts/error-handler.sh circuit close

# Fallback
bash integration-tools/scripts/error-handler.sh fallback "curl primary" "echo fallback"

# 查看错误日志
bash integration-tools/scripts/error-handler.sh errors
```

## API Adapter 详解

### 支持的方法

| 方法 | 说明 |
|------|------|
| GET | 获取资源 |
| POST | 创建资源 |
| PUT | 更新资源 |
| DELETE | 删除资源 |

### GraphQL 支持

- Query 查询
- Variables 变量
- Headers 自定义头

### 批量处理

- 并发请求
- 速率限制
- 错误收集

## Data Converter 详解

### 支持格式

| 输入 | 输出 |
|------|------|
| JSON | CSV, XML |
| CSV | JSON |
| XML | JSON |

### 工具

| 工具 | 功能 |
|------|------|
| beautify | 格式化JSON |
| minify | 压缩JSON |
| validate | 验证JSON |
| diff | 比较JSON |
| merge | 合并JSON |

## Error Handler 详解

### 错误类型

| 类型 | 处理方式 |
|------|----------|
| HTTP 4xx | 特定错误码处理 |
| HTTP 5xx | 服务器错误处理 |
| Network | 网络错误处理 |
| JSON | JSON解析错误 |

### 恢复策略

1. **Retry** - 指数退避重试
2. **Circuit Breaker** - 熔断保护
3. **Fallback** - 降级方案

## 最佳实践

### ✅ 应该做

1. **验证输入** - 转换前验证数据格式
2. **设置超时** - 避免请求挂起
3. **重试机制** - 网络不稳定时重试
4. **日志记录** - 记录错误便于排查

### ❌ 避免做

1. **硬编码URL** - 使用配置
2. **忽略错误** - 总是处理异常
3. **无限制重试** - 设置最大次数
4. **明文密钥** - 使用环境变量

---

(End of file)
