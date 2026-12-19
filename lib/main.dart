// Latest driver app code
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:geolocator/geolocator.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const ChakariaTaxiDriver());
}

const green = Color(0xFF168A52);
const darkGreen = Color(0xFF106B40);

class ChakariaTaxiDriver extends StatelessWidget {
  const ChakariaTaxiDriver({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Chakaria Taxi Driver',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: green),
        scaffoldBackgroundColor: const Color(0xFFF5F8F6),
        useMaterial3: true,
      ),
      home: const DriverLoginPage(),
    );
  }
}

class DriverMainPage extends StatefulWidget {
  const DriverMainPage({super.key});

  @override
  State<DriverMainPage> createState() => _DriverMainPageState();
}

class _DriverMainPageState extends State<DriverMainPage> {
  int selectedIndex = 0;
  bool isOnline = false;
  String rideStatus = 'নতুন রাইডের অপেক্ষায়';

  @override
  void initState() {
    super.initState();
    loadOnlineStatus();
  }

  Future<void> loadOnlineStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .get();

      if (!mounted) return;

      if (doc.exists) {
        setState(() {
          isOnline = doc.data()?['online'] == true;
        });
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'অবস্থা লোড করা যায়নি');
      }
    }
  }

  Future<void> updateOnlineStatus(bool value) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final previousStatus = isOnline;

    setState(() => isOnline = value);

    try {
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .update({
        'online': value,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        showMessage(
          context,
          value ? 'আপনি এখন অনলাইন' : 'আপনি এখন অফলাইন',
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => isOnline = previousStatus);
      showMessage(context, 'অবস্থা সংরক্ষণ হয়নি: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(
        isOnline: isOnline,
        onOnlineChanged: updateOnlineStatus,
        rideStatus: rideStatus,
        onAccept: () {
          if (!isOnline) {
            showMessage(context, 'আগে অনলাইন চালু করুন');
            return;
          }
          setState(() => rideStatus = 'রাইড গ্রহণ করা হয়েছে');
          showMessage(context, 'রাইড গ্রহণ করা হয়েছে');
        },
      ),
      RideTab(
        status: rideStatus,
        onStatusChanged: (value) {
          setState(() => rideStatus = value);
        },
      ),
      const VehicleTab(),
      const EarningsTab(),
      const ProfileTab(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          setState(() => selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'হোম',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_taxi_outlined),
            selectedIcon: Icon(Icons.local_taxi),
            label: 'রাইড',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            label: 'গাড়ি',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: 'আয়',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'প্রোফাইল',
          ),
        ],
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  final bool isOnline;
  final ValueChanged<bool> onOnlineChanged;
  final String rideStatus;
  final VoidCallback onAccept;

  const HomeTab({
    super.key,
    required this.isOnline,
    required this.onOnlineChanged,
    required this.rideStatus,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Chakaria Taxi',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: darkGreen,
            ),
          ),
          const Text('ড্রাইভার ড্যাশবোর্ড'),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isOnline ? green : Colors.blueGrey,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('আপনার অবস্থা',
                          style: TextStyle(color: Colors.white)),
                      SizedBox(height: 6),
                      Text(
                        'অনলাইন / অফলাইন',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: isOnline,
                  onChanged: onOnlineChanged,
                  activeColor: Colors.white,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'আজকের আয়',
                  value: '৳ ০',
                  icon: Icons.payments,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'আজকের রাইড',
                  value: '০',
                  icon: Icons.local_taxi,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'নতুন রাইডের অনুরোধ',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.location_on, color: green),
                      SizedBox(width: 8),
                      Text('চকরিয়া'),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.only(left: 10),
                    child: Icon(Icons.more_vert, color: Colors.grey),
                  ),
                  const Row(
                    children: [
                      Icon(Icons.flag, color: Colors.red),
                      SizedBox(width: 8),
                      Text('কক্সবাজার'),
                    ],
                  ),
                  const Divider(height: 25),
                  Text('বর্তমান অবস্থা: $rideStatus'),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onAccept,
                      child: const Text('রাইড গ্রহণ করুন'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'আপনার কাজের অগ্রগতি',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const ListTile(
            leading: Icon(Icons.verified_user, color: green),
            title: Text('ড্রাইভার অ্যাকাউন্ট'),
            subtitle: Text('প্রোফাইল সম্পূর্ণ করুন'),
          ),
        ],
      ),
    );
  }
}

class RideTab extends StatelessWidget {
  final String status;
  final ValueChanged<String> onStatusChanged;

  const RideTab({
    super.key,
    required this.status,
    required this.onStatusChanged,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Center(child: Text('আগে লগইন করুন'));
    }

    return SafeArea(
      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('booking')
            .where('status', isEqualTo: 'requested')
            .snapshots(),
        builder: (context, newSnapshot) {
          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('booking')
                .where('driverId', isEqualTo: user.uid)
                .snapshots(),
            builder: (context, driverSnapshot) {
              if (newSnapshot.hasError || driverSnapshot.hasError) {
                return const Center(
                  child: Text('রাইড লোড করা যাচ্ছে না।'),
                );
              }

              if (newSnapshot.connectionState ==
                      ConnectionState.waiting ||
                  driverSnapshot.connectionState ==
                      ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final activeRides = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
              final completedRides = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
              final cancelledRides = <QueryDocumentSnapshot<Map<String, dynamic>>>[];

              for (final ride in driverSnapshot.data!.docs) {
               final rideStatus = ride.data()['status'];

               if (rideStatus == 'accepted' ||
                   rideStatus == 'started') {
                  activeRides.add(ride);
                 } else if (rideStatus == 'completed') {
                   completedRides.add(ride);
                 } else if (rideStatus == 'cancelled') {
                  cancelledRides.add(ride);
                 }
               }

              return ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const Text(
                    'নতুন বুকিং',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text('বর্তমান অবস্থা: $status'),

                  const SizedBox(height: 12),

                  if (newSnapshot.data!.docs.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('এখনো কোনো নতুন বুকিং নেই।'),
                      ),
                    ),

                  ...newSnapshot.data!.docs.map((booking) {
                    final data = booking.data();

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'নতুন রাইড',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text('যাত্রা শুরু: ${data['pickup'] ?? ''}'),
                            Text('গন্তব্য: ${data['destination'] ?? ''}'),
                            Text('গাড়ি: ${data['vehicle'] ?? ''}'),
                            Text('পেমেন্ট: ${data['payment'] ?? ''}'),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: () async {
                                  try {
                                    final driverDoc = await FirebaseFirestore.instance
                                      .collection('drivers')
                                      .doc(user.uid)
                                      .get();

                                    if (!driverDoc.exists) {
                                      throw Exception('ড্রাইভারের তথ্য পাওয়া যায়নি');
                                    } 

                                    final driverData = driverDoc.data()!;

                                    await booking.reference.update({
                                     'status': 'accepted',
                                     'driverId': user.uid,
                                     'driverName': driverData['name'] ?? '',
                                     'driverPhone': driverData['phone'] ?? '',
                                     'vehicleType': driverData['vehicleType'] ?? '',
                                     'vehicleNumber': driverData['vehicleNumber'] ?? '',
                                     'updatedAt': FieldValue.serverTimestamp(),
                                    });
              
                                    onStatusChanged('রাইড গ্রহণ করা হয়েছে');

                                    if (!context.mounted) return;

                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            DriverRideDetailsPage(
                                          bookingData: {
                                            ...data,
                                            'status': 'accepted',
                                          },
                                          bookingId: booking.id,
                                        ),
                                      ),
                                    );
                                  } catch (e) {
                                    showMessage(
                                      context,
                                      'রাইড গ্রহণ করা যায়নি: $e',
                                    );
                                  }
                                },
                                child: const Text('রাইড গ্রহণ করুন'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 20),

                  const Text(
                    'চলমান রাইড',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (activeRides.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('কোনো চলমান রাইড নেই।'),
                      ),
                    ),

                  ...activeRides.map((ride) {
                    final data = ride.data();

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        title: Text(
                          '${data['pickup'] ?? ''} → ${data['destination'] ?? ''}',
                        ),
                        subtitle: Text(
                          'গাড়ি: ${data['vehicle'] ?? ''}\n'
                          'অবস্থা: ${data['status']}',
                        ),
                        isThreeLine: true,
                        trailing: data['status'] == 'accepted'
                         ? IconButton(
                            tooltip: 'রাইড বাতিল করুন',
                            icon: const Icon(
                             Icons.cancel_outlined,
                             color: Colors.red,
                             size: 30,
                            ),
                            onPressed: () async {
                             final confirm = await showDialog<bool>(
                              context: context,
                               builder: (dialogContext) => AlertDialog(
                                title: const Text('রাইড বাতিল করবেন?'),
                                 content: const Text(
                                  'আপনি কি এই রাইডটি বাতিল করতে চান?',
                                ),
                                actions: [
                                 TextButton(
                                  onPressed: () =>
                                    Navigator.pop(dialogContext, false),
                                  child: const Text('না'),
                                 ),
                                 FilledButton(
                                  onPressed: () =>
                                    Navigator.pop(dialogContext, true),
                                  style: FilledButton.styleFrom(
                                   backgroundColor: Colors.red,
                                  ),
                                  child: const Text('হ্যাঁ, বাতিল করুন'),
                                 ),
                                ],
                               ),
                              );

                              if (confirm != true) return;

                              try {
                               await FirebaseFirestore.instance.runTransaction(
                                (transaction) async {
                                 final snapshot =
                                   await transaction.get(ride.reference);

                                 if (!snapshot.exists) {
                                  throw Exception('রাইড পাওয়া যায়নি');
                                 }

                                 final currentData = snapshot.data()!;

                                 if (currentData['driverId'] != user.uid ||
                                     currentData['status'] != 'accepted') {
                                  throw Exception(
                                   'এই রাইডটি এখন বাতিল করা যাবে না',
                                 );
                                }

                                transaction.update(ride.reference, {
                                 'status': 'cancelled',
                                 'cancelledBy': 'driver',
                                 'cancelledAt':
                                   FieldValue.serverTimestamp(),
                                 'updatedAt':
                                   FieldValue.serverTimestamp(),
                                });
                               },
                              );

                              if (!context.mounted) return;

                              showMessage(context, 'রাইড বাতিল করা হয়েছে');
                             } catch (e) {
                              if (!context.mounted) return;

                             showMessage(context, 'রাইড বাতিল হয়নি: $e');
                            }
                           },
                          )
                        : const Icon(Icons.arrow_forward_ios),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DriverRideDetailsPage(
                                bookingData: data,
                                bookingId: ride.id,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  }),
                  const SizedBox(height: 20),

                  const Text(
                    'রাইড ইতিহাস',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (completedRides.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('এখনো কোনো সম্পন্ন রাইড নেই।'),
                      ),
                    ),

                  ...completedRides.map((ride) {
                    final data = ride.data();

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                        ),
                        title: Text(
                          '${data['pickup'] ?? ''} → ${data['destination'] ?? ''}',
                        ),
                        subtitle: Text(
                          'গাড়ি: ${data['vehicle'] ?? ''}\n'
                          'অবস্থা: সম্পন্ন',
                        ),
                        isThreeLine: true,
                      ),
                    );
                  }),
                  const SizedBox(height: 20),

                  const Text(
                   'বাতিল রাইড',
                   style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                   ),
                  ),

                  const SizedBox(height: 12),

                  if (cancelledRides.isEmpty)
                 const Card(
                  child: Padding(
                   padding: EdgeInsets.all(16),
                    child: Text('এখনো কোনো বাতিল রাইড নেই।'),
                  ),
                 ),

                ...cancelledRides.map((ride) {
                 final data = ride.data();

                 final cancelledBy =
                   (data['cancelledBy'] ?? '').toString();

                 return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                   leading: const Icon(
                    Icons.cancel,
                    color: Colors.red,
                 ),
                 title: Text(
                  '${data['pickup'] ?? ''} → ${data['destination'] ?? ''}',
                 ),
                 subtitle: Text(
                  'গাড়ি: ${data['vehicle'] ?? ''}\n'
                  'অবস্থা: রাইড বাতিল\n'
                  'বাতিল করেছেন: '
                  '${cancelledBy == 'passenger' ? 'যাত্রী' :
               cancelledBy == 'driver' ? 'ড্রাইভার' : 'তথ্য নেই'}',
                 ),
                 isThreeLine: true,
                ),
               );
              }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class VehicleTab extends StatelessWidget {
  const VehicleTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'আমার গাড়ি',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const VehicleInfoCard(
            icon: Icons.directions_car,
            title: 'গাড়ির ধরন',
            value: 'তথ্য যোগ করা হয়নি',
          ),
          const VehicleInfoCard(
            icon: Icons.confirmation_number,
            title: 'গাড়ির নম্বর',
            value: 'তথ্য যোগ করা হয়নি',
          ),
          const VehicleInfoCard(
            icon: Icons.event,
            title: 'গাড়ির কাগজপত্র',
            value: 'তথ্য যোগ করা হয়নি',
          ),
          const SizedBox(height: 15),
          FilledButton.icon(
            onPressed: () => showMessage(
              context,
              'গাড়ির তথ্য যোগ করার ব্যবস্থা পরে যুক্ত হবে',
            ),
            icon: const Icon(Icons.add),
            label: const Text('গাড়ির তথ্য যোগ করুন'),
          ),
        ],
      ),
    );
  }
}

class EarningsTab extends StatelessWidget {
  const EarningsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'আমার আয়',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: green,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              children: [
                Text('মোট আয়', style: TextStyle(color: Colors.white)),
                SizedBox(height: 8),
                Text(
                  '৳ ০',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const StatCard(
            title: 'আজকের আয়',
            value: '৳ ০',
            icon: Icons.today,
          ),
          const SizedBox(height: 12),
          const StatCard(
            title: 'সম্পন্ন রাইড',
            value: '০',
            icon: Icons.check_circle_outline,
          ),
          const SizedBox(height: 18),
          const Text(
            'পেমেন্ট পদ্ধতি',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.account_balance_wallet, color: green),
              title: Text('বিকাশ / নগদ / ক্যাশ'),
              subtitle: Text('পেমেন্ট তথ্য পরে যুক্ত হবে'),
            ),
          ),
        ],
      ),
    );
  }
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'আমার প্রোফাইল',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          const CircleAvatar(
            radius: 42,
            backgroundColor: green,
            child: Icon(Icons.person, size: 48, color: Colors.white),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'ড্রাইভারের প্রোফাইল',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ),
          Center(
            child: Text(user?.phoneNumber ?? 'মোবাইল নম্বর'),
          ),
          const SizedBox(height: 20),

          ProfileMenu(
            icon: Icons.person_outline,
            title: 'ব্যক্তিগত তথ্য',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const DriverPersonalInfoPage(),
                ),
              );
            },
          ),
          ProfileMenu(
           icon: Icons.description_outlined,
           title: 'ডকুমেন্ট',
           onTap: () {
            Navigator.push(
             context,
             MaterialPageRoute(
              builder: (_) => const
          DriverDocumentsPage(),
             ),
            );
           },
          ),
          ProfileMenu(
            icon: Icons.help_outline,
            title: 'সহায়তা কেন্দ্র',
            onTap: () => showMessage(context, 'সহায়তা কেন্দ্র তৈরি করা হবে'),
          ),
          ProfileMenu(
            icon: Icons.settings_outlined,
            title: 'সেটিংস',
            onTap: () => showMessage(context, 'সেটিংস পেজ তৈরি করা হবে'),
          ),
          ProfileMenu(
            icon: Icons.logout,
            title: 'লগআউট',
            onTap: () => showMessage(context, 'লগআউট ব্যবস্থা যুক্ত করা হবে'),
          ),
        ],
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: green, size: 28),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class VehicleInfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const VehicleInfoCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: green),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }
}

class DriverPersonalInfoPage extends StatefulWidget {
  const DriverPersonalInfoPage({super.key});

  @override
  State<DriverPersonalInfoPage> createState() =>
      _DriverPersonalInfoPageState();
}

class _DriverPersonalInfoPageState
    extends State<DriverPersonalInfoPage> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final vehicleNumberController = TextEditingController();

  String? vehicleType;
  bool loading = true;
  bool saving = false;

  final db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    loadDriverInfo();
  }

  Future<void> loadDriverInfo() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      setState(() => loading = false);
      return;
    }

    try {
      final doc = await db.collection('drivers').doc(user.uid).get();

      if (doc.exists) {
        final data = doc.data()!;

        nameController.text = data['name'] ?? '';
        phoneController.text =
            data['phone'] ?? user.phoneNumber ?? '';
        vehicleNumberController.text =
            data['vehicleNumber'] ?? '';

        final savedType = data['vehicleType'];
        if (['কার', 'CNG', 'ইজিবাইক', 'বাইক'].contains(savedType)) {
          vehicleType = savedType;
        }
      } else {
        phoneController.text = user.phoneNumber ?? '';
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'তথ্য লোড করা যায়নি');
      }
    }

    if (mounted) {
      setState(() => loading = false);
    }
  }

  Future<void> saveDriverInfo() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(context, 'আগে লগইন করুন');
      return;
    }

    if (nameController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        vehicleType == null ||
        vehicleNumberController.text.trim().isEmpty) {
      showMessage(context, 'সব তথ্য পূরণ করুন');
      return;
    }

    setState(() => saving = true);

    try {
      await db.collection('drivers').doc(user.uid).set({
        'name': nameController.text.trim(),
        'phone': phoneController.text.trim(),
        'vehicleType': vehicleType,
        'vehicleNumber': vehicleNumberController.text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        showMessage(context, 'ব্যক্তিগত তথ্য সংরক্ষণ হয়েছে');
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'সংরক্ষণ হয়নি: $e');
      }
    }

    if (mounted) {
      setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    vehicleNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('ব্যক্তিগত তথ্য'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'ড্রাইভারের নাম',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.person),
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'মোবাইল নম্বর',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.phone),
            ),
          ),
          const SizedBox(height: 16),

          DropdownButtonFormField<String>(
            value: vehicleType,
            decoration: const InputDecoration(
              labelText: 'গাড়ির ধরন',
              border: OutlineInputBorder(),
            ),
            items: ['কার', 'CNG', 'ইজিবাইক', 'বাইক']
                .map((type) => DropdownMenuItem(
                      value: type,
                      child: Text(type),
                    ))
                .toList(),
            onChanged: (value) {
              setState(() => vehicleType = value);
            },
          ),
          const SizedBox(height: 16),

          TextField(
            controller: vehicleNumberController,
            decoration: const InputDecoration(
              labelText: 'গাড়ির রেজিস্ট্রেশন নম্বর',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.directions_car),
            ),
          ),
          const SizedBox(height: 24),

          ElevatedButton(
            onPressed: saving ? null : saveDriverInfo,
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 52),
            ),
            child: saving
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('তথ্য সংরক্ষণ করুন'),
          ),
        ],
      ),
    );
  }
}

class DriverDocumentsPage extends StatefulWidget {
  const DriverDocumentsPage({super.key});

  @override
  State<DriverDocumentsPage> createState() =>
      _DriverDocumentsPageState();
}

class _DriverDocumentsPageState
    extends State<DriverDocumentsPage> {
  final licenseController = TextEditingController();
  final vehicleNumberController = TextEditingController();
  final notesController = TextEditingController();

  bool loading = true;
  bool saving = false;
  String documentStatus = 'pending';

  final db = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    loadDocuments();
  }

  Future<void> loadDocuments() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      final doc = await db
          .collection('drivers')
          .doc(user.uid)
          .get();

      if (doc.exists) {
        final data = doc.data()!;

        licenseController.text =
            data['licenseNumber'] ?? '';

        vehicleNumberController.text =
            data['vehicleNumber'] ?? '';

        notesController.text =
            data['documentNotes'] ?? '';

        documentStatus =
            data['documentStatus'] ?? 'pending';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('তথ্য লোড হয়নি: $e')),
        );
      }
    }

    if (mounted) {
      setState(() => loading = false);
    }
  }

  Future<void> saveDocuments() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    if (licenseController.text.trim().isEmpty ||
        vehicleNumberController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('লাইসেন্স ও গাড়ির নম্বর লিখুন'),
        ),
      );
      return;
    }

    setState(() => saving = true);

    try {
      await db.collection('drivers').doc(user.uid).set({
        'licenseNumber': licenseController.text.trim(),
        'vehicleNumber': vehicleNumberController.text.trim(),
        'documentNotes': notesController.text.trim(),
        'documentUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ডকুমেন্টের তথ্য সংরক্ষণ হয়েছে'),
            backgroundColor: green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('সংরক্ষণ হয়নি: $e')),
        );
      }
    }

    if (mounted) {
      setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    licenseController.dispose();
    vehicleNumberController.dispose();
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('আমার ডকুমেন্ট'),
        backgroundColor: green,
        foregroundColor: Colors.white,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ড্রাইভারের প্রয়োজনীয় কাগজপত্রের তথ্য',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 20),

                  TextField(
                    controller: licenseController,
                    decoration: const InputDecoration(
                      labelText: 'ড্রাইভিং লাইসেন্স নম্বর',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: vehicleNumberController,
                    decoration: const InputDecoration(
                      labelText: 'গাড়ির রেজিস্ট্রেশন নম্বর',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.directions_car),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: notesController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'অন্যান্য কাগজপত্রের তথ্য',
                      hintText: 'প্রয়োজনীয় তথ্য লিখুন',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            documentStatus == 'verified'
                                ? 'যাচাই সম্পন্ন'
                                : documentStatus == 'rejected'
                                    ? 'ডকুমেন্ট সংশোধন প্রয়োজন'
                                    : 'যাচাইয়ের অপেক্ষায়',
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving ? null : saveDocuments,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.all(15),
                      ),
                      child: saving
                          ? const CircularProgressIndicator(
                              color: Colors.white,
                            )
                          : const Text('তথ্য সংরক্ষণ করুন'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class ProfileMenu extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const ProfileMenu({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: green),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

class DriverLoginPage extends StatefulWidget {
  const DriverLoginPage({super.key});

  @override
  State<DriverLoginPage> createState() => _DriverLoginPageState();
}

class _DriverLoginPageState extends State<DriverLoginPage> {
  final phoneController = TextEditingController();
  final otpController = TextEditingController();

  String verificationId = '';
  bool otpSent = false;
  bool loading = false;
  
    Future<void> openNextPage() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .get();

      if (!mounted) return;

      if (doc.exists) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const DriverMainPage(),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => const DriverRegistrationPage(),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, 'তথ্য যাচাই করা যায়নি: $e');
      }
    }
  }

  Future<void> sendOtp() async {
    final phone = phoneController.text.trim();

    if (phone.isEmpty) {
      showMessage(context, 'মোবাইল নম্বর লিখুন');
      return;
    }

    setState(() => loading = true);

    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (credential) async {
  try {
    await FirebaseAuth.instance.signInWithCredential(credential);
    if (!mounted) return;
    await openNextPage();
  } catch (e) {
    if (mounted) showMessage(context, 'লগইন হয়নি: $e');
  }
},
      verificationFailed: (e) {
        if (!mounted) return;
        setState(() => loading = false);
        showMessage(context, 'সমস্যা হয়েছে: ${e.message}');
      },
      codeSent: (id, token) {
        if (!mounted) return;
        setState(() {
          verificationId = id;
          otpSent = true;
          loading = false;
        });
        showMessage(context, 'OTP পাঠানো হয়েছে');
      },
      codeAutoRetrievalTimeout: (id) {
        verificationId = id;
      },
    );
  }

  Future<void> verifyOtp() async {
    if (otpController.text.trim().isEmpty ||
        verificationId.isEmpty) {
      showMessage(context, 'OTP কোড লিখুন');
      return;
    }

    setState(() => loading = true);

    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpController.text.trim(),
      );

      await FirebaseAuth.instance.signInWithCredential(credential);

      if (!mounted) return;

      await openNextPage();
      
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      showMessage(context, 'OTP সঠিক নয়: $e');
    }
  }

  @override
  void dispose() {
    phoneController.dispose();
    otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ড্রাইভার লগইন')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.local_taxi,
                size: 65, color: green),
            const SizedBox(height: 20),
            const Text(
              'Chakaria Taxi Driver',
              style: TextStyle(
                  fontSize: 23, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 25),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'মোবাইল নম্বর',
                hintText: '+8801600835618',
                border: OutlineInputBorder(),
              ),
            ),
            if (otpSent) ...[
              const SizedBox(height: 15),
              TextField(
                controller: otpController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'OTP কোড',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading
                    ? null
                    : otpSent ? verifyOtp : sendOtp,
                child: Text(
                  loading
                      ? 'অপেক্ষা করুন...'
                      : otpSent ? 'লগইন করুন' : 'OTP পাঠান',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DriverRegistrationPage extends StatefulWidget {
  const DriverRegistrationPage({super.key});

  @override
  State<DriverRegistrationPage> createState() =>
      _DriverRegistrationPageState();
}

class _DriverRegistrationPageState
    extends State<DriverRegistrationPage> {
  final nameController = TextEditingController();
  final vehicleController = TextEditingController();
  final numberController = TextEditingController();
  final licenseController = TextEditingController();

  bool loading = false;

  Future<void> saveRegistration() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage(context, 'আগে লগইন করুন');
      return;
    }

    if (nameController.text.trim().isEmpty ||
        vehicleController.text.trim().isEmpty ||
        numberController.text.trim().isEmpty ||
        licenseController.text.trim().isEmpty) {
      showMessage(context, 'সব তথ্য পূরণ করুন');
      return;
    }

    setState(() => loading = true);

    try {
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .set({
        'name': nameController.text.trim(),
        'phone': user.phoneNumber ?? '',
        'vehicleType': vehicleController.text.trim(),
        'vehicleNumber': numberController.text.trim(),
        'licenseNumber': licenseController.text.trim(),
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const DriverMainPage(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'তথ্য সংরক্ষণ হয়নি: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    vehicleController.dispose();
    numberController.dispose();
    licenseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ড্রাইভার রেজিস্ট্রেশন')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'আপনার তথ্য দিন',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'ড্রাইভারের নাম',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: vehicleController,
            decoration: const InputDecoration(
              labelText: 'গাড়ির ধরন',
              hintText: 'যেমন: সিএনজি, কার, মাইক্রোবাস',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: numberController,
            decoration: const InputDecoration(
              labelText: 'গাড়ির নম্বর',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: licenseController,
            decoration: const InputDecoration(
              labelText: 'ড্রাইভিং লাইসেন্স নম্বর',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: loading ? null : saveRegistration,
              child: Text(
                loading ? 'সংরক্ষণ হচ্ছে...' : 'রেজিস্ট্রেশন সম্পন্ন করুন',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DriverRideDetailsPage extends StatefulWidget {
  final Map<String, dynamic> bookingData;
  final String bookingId;

  const DriverRideDetailsPage({
    super.key,
    required this.bookingData,
    required this.bookingId,
  });

  @override
  State<DriverRideDetailsPage> createState() =>
      _DriverRideDetailsPageState();
}

class _DriverRideDetailsPageState
    extends State<DriverRideDetailsPage> {
  late String rideStatus;
  bool loading = false;

  StreamSubscription<Position>? locationSubscription;

  @override
  void initState() {
    super.initState();
    rideStatus = widget.bookingData['status'] ?? 'accepted';
  }
  
Future<void> startLiveTracking() async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    throw Exception('ড্রাইভার লগইন করা নেই');
  }

  bool serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

  if (!serviceEnabled) {
    throw Exception('মোবাইলের GPS চালু করুন');
  }

  LocationPermission permission =
      await Geolocator.checkPermission();

  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    throw Exception('লোকেশন অনুমতি প্রয়োজন');
  }

  await locationSubscription?.cancel();

  final settings = AndroidSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 10,
    intervalDuration: const Duration(seconds: 10),
  );

  locationSubscription = Geolocator.getPositionStream(
    locationSettings: settings,
  ).listen((position) async {
    try {
      await FirebaseFirestore.instance
       .collection('booking')
       .doc(widget.bookingId)
             .update({
        'currentLatitude': position.latitude,
        'currentLongitude': position.longitude,
        'locationUpdatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Location update error: $e');
    }
  });
}

  Future<void> stopLiveTracking() async {
    await locationSubscription?.cancel();
    locationSubscription = null;

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(user.uid)
          .update({
        'isTracking': false,
        'trackingBookingId': FieldValue.delete(),
        'locationUpdatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

 Future<void> updateRideStatus(String newStatus) async {
  if (loading) return;

  setState(() {
    loading = true;
  });

  try {
    // প্রথমে বুকিংয়ের অবস্থা পরিবর্তন
    await FirebaseFirestore.instance
        .collection('booking')
        .doc(widget.bookingId)
        .update({
      'status': newStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (!mounted) return;

    setState(() {
      rideStatus = newStatus;
    });

    // যাত্রা শুরু হলে GPS চালু
    if (newStatus == 'started') {
      await startLiveTracking();
    }

    // যাত্রা সম্পন্ন হলে GPS বন্ধ
    if (newStatus == 'completed') {
      await stopLiveTracking();
    }

    if (!mounted) return;

    setState(() {
      loading = false;
    });

    showMessage(
      context,
      newStatus == 'started'
          ? 'যাত্রা শুরু হয়েছে, লাইভ ট্র্যাকিং চালু'
          : 'যাত্রা সম্পন্ন হয়েছে, ট্র্যাকিং বন্ধ',
    );

  } catch (e) {
    if (!mounted) return;

    setState(() {
      loading = false;
    });

    showMessage(context, 'সমস্যা হয়েছে: $e');
  }
} 

  @override
  void dispose() {
    locationSubscription?.cancel();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('booking')
          .doc(widget.bookingId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('রাইডের তথ্য লোড করতে সমস্যা হয়েছে'),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (!snapshot.data!.exists) {
          return const Scaffold(
            body: Center(
              child: Text('রাইডটি পাওয়া যায়নি'),
            ),
          );
        }

        final data =
            snapshot.data!.data() as Map<String, dynamic>;

        final currentStatus = data['status'] ?? 'accepted';

        return Scaffold(
          appBar: AppBar(
            title: const Text('রাইডের বিস্তারিত'),
            backgroundColor: green,
            foregroundColor: Colors.white,
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                'রাইডের তথ্য',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: green,
                ),
              ),
              const SizedBox(height: 20),

              if (currentStatus == 'cancelled')
                const Card(
                  color: Color(0xFFFFEBEE),
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'যাত্রী রাইড বাতিল করেছেন',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                       color: Colors.red,
                      ),
                    ),
                  ),
                )
              else
                Text(
                  'বর্তমান অবস্থা: $currentStatus',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

              const SizedBox(height: 20),

              Text('যাত্রা শুরু: ${data['pickup'] ?? ''}'),
              const SizedBox(height: 15),

              Text('গন্তব্য: ${data['destination'] ?? ''}'),
              const SizedBox(height: 15),
 
              Text('গাড়ি: ${data['vehicle'] ?? ''}'),
              const SizedBox(height: 15),

              Text('পেমেন্ট: ${data['payment'] ?? ''}'),
              const SizedBox(height: 30),

              if (loading)
                const Center(
                  child: CircularProgressIndicator(),
                ),

              if (!loading && currentStatus == 'accepted')
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => updateRideStatus('started'),
                    child: const Text('যাত্রা শুরু করুন'),
                  ),
                ),
 
              if (!loading && currentStatus == 'started')
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => updateRideStatus('completed'),
                    child: const Text('যাত্রা সম্পন্ন করুন'),
                  ),
                ),

              if (currentStatus == 'completed')
                const Center(
                  child: Text(
                    'রাইড সফলভাবে সম্পন্ন হয়েছে!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: green,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
