import 'package:flutter/material.dart';
import 'package:perplexity/pages/chatpage.dart';
import 'package:perplexity/pages/sidebar.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          SideBar(),
          ChatPage(),
        ],
      ),
    );
  }
}
