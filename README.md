# Integration Tools

集成工具包 - REST/GraphQL API适配器、数据格式转换器、错误处理框架。

## Features

- **API Adapter** - REST/GraphQL 调用
- **Data Converter** - JSON/XML/CSV 转换
- **Error Handler** - 重试、熔断、fallback

## Install

```bash
npx skills add wukai8289/integration-tools -g -y
```

## Usage

### API Calls
```bash
bash integration-tools/scripts/adapter.sh rest GET https://api.example.com
bash integration-tools/scripts/adapter.sh graphql https://api.example.com "{users {id}}"
```

### Data Conversion
```bash
bash integration-tools/scripts/convert.sh json2csv data.json
bash integration-tools/scripts/convert.sh beautify data.json
```

### Error Handling
```bash
bash integration-tools/scripts/error-handler.sh catch "401"
bash integration-tools/scripts/error-handler.sh retry "curl api" 3
```

## Scripts

| Script | Purpose |
|--------|---------|
| adapter.sh | API 调用 |
| convert.sh | 数据转换 |
| error-handler.sh | 错误处理 |

## License

MIT
