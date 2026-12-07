
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../services/connectivity_service.dart';

class ConnectivityBanner extends StatelessWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final ConnectivityService connectivity =
        ConnectivityService.instance;

    return AnimatedBuilder(
      animation: connectivity,
      builder: (BuildContext context, Widget? child) {
        if (!connectivity.isOffline) {
          return const SizedBox.shrink();
        }

        final bool noNetwork =
            connectivity.status ==
                AppConnectivityStatus.noNetwork;

        final String message = noNetwork
            ? bi('No network connection. Connect to Wi-Fi or mobile data.',
                '네트워크 연결이 없습니다. Wi-Fi 또는 모바일 데이터를 연결해 주세요.',
                sep: ' / ')
            : bi('Connected to a network, but internet access is unavailable.',
                '네트워크에는 연결되어 있지만 인터넷을 사용할 수 없습니다.',
                sep: ' / ');

        return SafeArea(
          bottom: false,
          child: Container(
            width: double.infinity,
            color: const Color(0xFFFFF3E0),
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.wifi_off,
                    color: Color(0xFFB45309),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Color(0xFF92400E),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
