# skills

## 使用方式

把要用的 skill 資料夾複製或 symlink 到 `~/.claude/skills/`：

```bash
ln -s "$(pwd)/client-handoff-package" ~/.claude/skills/client-handoff-package
```

## 工作交付

| Skill | 用途 | 觸發口令 |
|---|---|---|
| [client-handoff-package](client-handoff-package/) | 打包要交給客戶的原始碼：拿掉 git、CI/CD、Docker 等設定，掃描機密，產出可以直接執行的 zip | 「打包原始碼給客戶」「交付原始碼」「原始碼交付包」 |
