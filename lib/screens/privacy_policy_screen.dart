import 'package:flutter/material.dart';
import '../constants/app_info.dart';

/// 应用内隐私政策页面
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('隐私政策', style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        foregroundColor: Colors.black,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildHeaderCard(),
          const SizedBox(height: 16),
          _buildSection(
            title: '1. 数据收集与存储方式',
            paragraphs: const [
              '「成长日记」是一款纯客户端工具，没有账号注册体系，没有开发者自建后端服务器，也不集成任何第三方广告、数据分析或崩溃上报 SDK。',
              '您记录的所有宝宝昵称、出生日期、受孕日期、日记文字、照片与视频，仅保存在您的设备本地缓存及您自行配置、可控的 WebDAV 服务器中。开发者及任何第三方均无法访问、收集或获取您的上述内容。',
              '当您使用“演示模式”时，内置样例数据与体验期间的操作仅保存在设备内存中，不上传至任何服务器。',
            ],
          ),
          _buildSection(
            title: '2. 权限使用说明',
            paragraphs: const [
              '• 相册读取与写入权限：仅在您主动选择照片/视频创建日记，或将日记中的照片/视频保存到系统相册时申请。',
              '• 相机与麦克风权限：仅在您主动使用应用内拍照、录像或扫描配置二维码时申请，不会在后台静默开启。',
              '• 本地网络权限：仅在连接您局域网内的 WebDAV 服务器或与电视端扫码配对时使用。',
              '• 位置信息权限（仅使用期间）：仅当您在 WebDAV 镜像设置页主动触发识别当前 Wi-Fi 名称（SSID）以便自动切换内网地址时申请。该信息仅在本地用于匹配镜像，拒绝授权不影响任何核心记录与同步功能。',
            ],
          ),
          _buildSection(
            title: '3. 儿童信息保护与监护人说明',
            paragraphs: const [
              '本应用面向家长或法定监护人使用，帮助家庭记录儿童成长瞬间，而非面向儿童独立使用的应用。',
              '由监护人自主决定是否填写宝宝信息以及是否将其同步至个人 WebDAV 服务器。请妥善保管您自己的 WebDAV 服务器地址、账号密码以及导出的配置二维码，仅在可信家庭成员间共享。',
            ],
          ),
          _buildSection(
            title: '4. 健康与孕期信息免责声明',
            paragraphs: const [
              AppInfo.healthDisclaimer,
              '如需专业孕期指导或儿童健康评估，请咨询具备执业资质的医疗机构。',
            ],
          ),
          _buildSection(
            title: '5. 数据删除与联系我们',
            paragraphs: const [
              '您可随时在应用内删除单条日记、清理本地媒体缓存，或在「设置 -> 应用设置 -> 配置管理」中清除本地宝宝配置，亦可在您自己的 WebDAV 服务器上直接删除对应目录。',
              '如对本隐私政策有任何疑问，可通过邮箱 ${AppInfo.supportEmail} 与开发者联系。',
            ],
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.pink.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.pink.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '${AppInfo.appName} 隐私政策',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '更新日期：2026 年 12 月 3 日 · 版本 v${AppInfo.version}',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 8),
          const Text(
            '我们尊重并保护您的家庭隐私。本应用不收集个人数据，您的数据完全由您自己掌控。',
            style: TextStyle(fontSize: 13, height: 1.5, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<String> paragraphs,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 10),
          ...paragraphs.map(
            (text) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Colors.grey.shade800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
