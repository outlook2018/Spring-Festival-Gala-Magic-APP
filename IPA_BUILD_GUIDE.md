# iOS 云端构建指南 (GitHub Actions)

由于你没有 Mac 电脑，我们使用 **GitHub Actions** 提供的免费 macOS 虚拟机来为你打包 IPA。

请按照以下步骤操作。

## 第一步：准备证书 (需要你操作)

你需要提供 iOS 开发证书和描述文件。如果你没有付费开发者账号，可以使用 Apple ID 申请免费的“个人开发证书” (Personal Team)，但有效期只有 7 天，且需要每周重新签名。

**如果你有 Mac 电脑（或借朋友的），导出证书最简单：**
1.  打开 Xcode，登录 Apple ID。
2.  自动生成签名（Signing & Capabilities -> Automatically manage signing）。
3.  打开“钥匙串访问 (Keychain Access)”，找到你的证书 (Apple Development: ...)。
4.  右键导出为 `.p12` 文件，设置一个密码（记好这个密码）。
5.  在 Xcode 中找到生成的 Provisioning Profile（通常在 `~/Library/MobileDevice/Provisioning Profiles`），复制出来，重命名为 `profile.mobileprovision`。

**如果你完全没有 Mac：**
这步比较麻烦，通常需要借助第三方工具或在线服务生成 `.p12` 和 `.mobileprovision`。
*建议借用一台 Mac 完成证书导出，或者使用付费服务如 AppStoreConnect 网页版（仅限付费账号）。*

---

## 第二步：创建 GitHub 仓库

1.  登录 GitHub，创建一个新仓库（Private 私有仓库即可，免费）。
2.  将你的代码推送到这个仓库。

```bash
git init
git add .
git commit -m "Initial commit"
git branch -M main
git remote add origin https://github.com/你的用户名/你的仓库名.git
git push -u origin main
```

---

## 第三步：配置 Secrets

为了安全，我们不能把证书直接放代码里，要放在 GitHub Secrets 中。

1.  进入仓库页面 -> **Settings** -> **Secrets and variables** -> **Actions**。
2.  点击 **New repository secret**，添加以下 5 个变量：

| Secret 名称 | 值 (Value) |
| :--- | :--- |
| `BUILD_CERTIFICATE_BASE64` | 将你的 `.p12` 文件转为 Base64 字符串填入。<br>*(转换命令: `base64 -i your_cert.p12` 或在线转换)* |
| `P12_PASSWORD` | 你导出 `.p12` 时设置的密码。 |
| `BUILD_PROVISION_PROFILE_BASE64` | 将你的 `.mobileprovision` 文件转为 Base64 字符串填入。 |
| `KEYCHAIN_PASSWORD` | 随便设一个强密码（用于临时虚拟机钥匙串）。 |
| `TEAM_ID` | 你的 Apple Team ID (在开发者账号或 Profile 文件中能找到，通常是10位字符)。 |

---

## 第四步：开始构建

1.  进入仓库页面 -> **Actions**。
2.  在左侧点击 **Build iOS IPA**。
3.  点击右侧的 **Run workflow** -> **Run workflow**。

等待几分钟（通常 10-20 分钟），构建完成后：
1.  点击该次运行记录。
2.  在底部 **Artifacts** 区域，你会看到 `calculator-ipa`。
3.  下载解压，里面就是你的 `.ipa` 文件！

---

## 第五步：安装到手机

因为是测试证书打包：
1.  使用 **爱思助手 (i4Tools)** 或 **iTunes** 将 IPA 安装到手机。
2.  在手机上：**设置 -> 通用 -> VPN与设备管理**，信任你的开发者证书。
