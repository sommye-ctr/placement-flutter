import 'package:flutter/material.dart';

import '../../locator.dart';
import '../../resources/R.dart';
import '../../services/push/push_router.dart';
import '../../services/push/push_service.dart';
import '../../shared/GlobalCache.dart';
import '../../views/CandidateDetailsView.dart';
import '../../views/ResultPageView.dart';
import '../../views/calendarView.dart';
import 'applyPage.dart';

class HomePage extends StatefulWidget {
  HomePage({super.key, this.initialTab = 0, this.season});

  final int initialTab;

  /// Season code for the Results tab, from a results notification
  final String? season;

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final PushRouter _pushRouter = locator<PushRouter>();
  bool _shownToPushRouter = false;

  final List<Tab> _bottomTab = const <Tab>[
    Tab(
      icon: Icon(Icons.check_circle),
      text: 'Apply',
    ),
    Tab(
      icon: Icon(Icons.insert_drive_file),
      text: 'Results',
    ),
    Tab(
      icon: Icon(Icons.perm_contact_calendar),
      text: 'Calendar',
    ),
    Tab(
      icon: Icon(Icons.person),
      text: 'Profile',
    )
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
        vsync: this, length: 4, initialIndex: widget.initialTab.clamp(0, 3));
    // Set once here, so the student's own filter survives leaving the tab
    final String? season = widget.season;
    if (season != null) locator<GlobalCache>().selectResultsSeason(season);
    // HomePage opens after login and on every launch while logged in
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      locator<PushService>().register();
      _shownToPushRouter = true;
      _pushRouter.homeShown();
    });
  }

  @override
  void dispose() {
    if (_shownToPushRouter) _pushRouter.homeClosed();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _homePageScaffold(context);
  }

  Widget _homePageScaffold(BuildContext context) {
    return ColoredBox(
      color: R.primaryCol,
      child: SafeArea(
        left: false,
        right: false,
        child:Scaffold(
              body: TabBarView(
                controller: _tabController,
                children: _tabSelector(),
              ),
              bottomNavigationBar: DecoratedBox(
                  decoration: BoxDecoration(color: Colors.white, boxShadow: [
                    BoxShadow(
                      color: Colors.grey.shade300,
                      blurRadius: 10.0,
                      spreadRadius: 2.0,
                      offset: Offset(0, -5),
                    ),
                  ]),
                  child: TabBar(
                    controller: _tabController,
                    tabs: _bottomTab,
                    indicatorPadding: EdgeInsets.all(5.0),
                    indicatorColor: R.primaryCol,
                    labelColor: R.primaryCol,
                    unselectedLabelColor: Colors.grey,
                  ))),
        ),
    )
    ;
  }

  List<Widget> _tabSelector() {
    return <Widget>[
      ApplyPage(),
      ResultPageView(),
      CalendarView(),
      CandidateDetailsView(),
    ];
  }
}
