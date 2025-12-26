import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:image_picker/image_picker.dart';

import '../../../services/api_service.dart';
import '../../../../widgets/custom_drawer.dart';
import 'package:gawe/features/resume/screens/upload_resume_form_screen.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ImagePicker _picker = ImagePicker();

  Map<String, dynamic>? _userProfile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  void _fetchProfile() async {
    final data = await ApiService.getProfile();
    if (!mounted) return;

    // DEBUG: Lihat di terminal (Run tab) apakah data avatar ada isinya?
    print("DEBUG DATA PROFIL: $data");

    setState(() {
      _userProfile = data;
      _isLoading = false;
    });
  }

  Future<void> _pickAndUploadImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);

      if (image != null) {
        setState(() => _isLoading = true);

        // Upload ke Server
        bool success = await ApiService.updateAvatar(File(image.path));

        if (!mounted) return;

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Foto profil berhasil diperbarui!')),
          );
          // PENTING: Panggil ini lagi untuk mengambil URL gambar terbaru dari server
          _fetchProfile();
        } else {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal upload foto.')),
          );
        }
      }
    } catch (e) {
      print("Error picking image: $e");
    }
  }

  void _deleteResume() async {
    bool confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Hapus Resume"),
            content:
                const Text("Apakah Anda yakin ingin menghapus resume ini?"),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text("Batal")),
              TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child:
                      const Text("Hapus", style: TextStyle(color: Colors.red))),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      setState(() => _isLoading = true);
      bool success = await ApiService.deleteResume();
      if (!mounted) return;
      if (success) {
        _fetchProfile();
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Resume berhasil dihapus')));
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal menghapus resume')));
      }
    }
  }

  void _launchResumeUrl(String url) async {
    final Uri uri = Uri.parse(url);
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not launch resume file')));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _navigateToUpload() async {
    final result = await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => const UploadResumeFormScreen()));
    if (!mounted) return;
    if (result == true) {
      setState(() => _isLoading = true);
      _fetchProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.primaryColor;
    final backgroundColor = theme.scaffoldBackgroundColor;
    final textColor = theme.textTheme.bodyMedium?.color ?? Colors.black87;
    final subTextColor =
        theme.textTheme.bodyMedium?.color?.withOpacity(0.6) ?? Colors.grey;
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    // === LOGIC URL GAMBAR YANG LEBIH KUAT ===
    String? avatarUrl;
    if (_userProfile != null && _userProfile!['avatar'] != null) {
      String path = _userProfile!['avatar'].toString();
      // Pastikan IP Address SAMA PERSIS dengan Laptop Anda
      avatarUrl = "http://192.168.1.7:8000/storage/$path";

      // DEBUG: Cek link ini bisa dibuka di browser laptop atau tidak?
      print("DEBUG URL FOTO: $avatarUrl");
    }

    final resumeUrl = _userProfile?['resume_path'] != null
        ? "http://192.168.1.7:8000/storage/${_userProfile!['resume_path']}"
        : null;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: backgroundColor,
        body: Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: backgroundColor,
      drawer:
          const SizedBox(width: 320, child: Drawer(child: CustomDrawerBody())),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(screenHeight * 0.1),
        child: Container(
          decoration: BoxDecoration(
            color: backgroundColor,
            border: Border(
                bottom: BorderSide(
                    color: theme.brightness == Brightness.dark
                        ? Colors.grey.shade800
                        : const Color(0xFFDDDDDD),
                    width: 1.3)),
          ),
          padding: EdgeInsets.only(
              top: screenHeight * 0.02, bottom: screenHeight * 0.005),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.045),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                      icon: Icon(Icons.arrow_back, color: textColor, size: 28),
                      onPressed: () => Navigator.of(context).pop()),
                  Text("Profile",
                      style: GoogleFonts.poppins(
                          color: textColor,
                          fontSize: 24,
                          fontWeight: FontWeight.w800)),
                  IconButton(
                      icon: Icon(Icons.more_vert, color: textColor, size: 28),
                      onPressed: () => _scaffoldKey.currentState?.openDrawer()),
                ],
              ),
            ),
          ),
        ),
      ),
      body: ScrollbarTheme(
        data: ScrollbarThemeData(
            thumbColor: WidgetStateProperty.all(theme.cardColor)),
        child: Scrollbar(
          controller: _scrollController,
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.symmetric(
                horizontal: screenWidth * 0.06, vertical: screenHeight * 0.02),
            child: Column(
              children: [
                // === GAMBAR PROFIL ===
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(100),
                      child: Container(
                        width: screenWidth * 0.43,
                        height: screenWidth * 0.43,
                        color: Colors.grey[200],
                        child: avatarUrl != null
                            ? Image.network(
                                avatarUrl,
                                fit: BoxFit.cover,
                                // ValueKey memaksa widget rebuild jika URL berubah (misal ganti foto)
                                key: ValueKey(avatarUrl),
                                errorBuilder: (context, error, stackTrace) {
                                  // Ini akan muncul di console jika gambar gagal load (misal 404 atau Permission denied)
                                  print("GAGAL LOAD GAMBAR: $error");
                                  return Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(Icons.broken_image,
                                          size: 40, color: Colors.grey),
                                      Text("Error",
                                          style: TextStyle(fontSize: 10))
                                    ],
                                  );
                                },
                                loadingBuilder:
                                    (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  return Center(
                                      child: CircularProgressIndicator(
                                          color: primaryColor));
                                },
                              )
                            : const Icon(Icons.person,
                                size: 80, color: Colors.grey),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 10,
                      child: InkWell(
                        onTap: _pickAndUploadImage,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: primaryColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: const Icon(Icons.camera_alt,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: screenHeight * 0.018),

                // Nama User & Job Title
                Text(_userProfile?['name'] ?? 'Guest User',
                    style: GoogleFonts.poppins(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: textColor),
                    textAlign: TextAlign.center),
                const SizedBox(height: 3),
                Text(_userProfile?['job_title'] ?? 'Job Title',
                    style: GoogleFonts.poppins(
                        fontSize: 22,
                        color: subTextColor,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 5),
                if (_userProfile?['location'] != null)
                  Text(_userProfile!['location'],
                      style: GoogleFonts.poppins(
                          fontSize: 16, color: subTextColor)),

                SizedBox(height: screenHeight * 0.018),

                // Bio
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    _userProfile?['bio'] ?? 'No bio available.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        fontSize: 16, color: textColor.withOpacity(0.9)),
                  ),
                ),

                SizedBox(height: screenHeight * 0.04),

                // Tombol Resume
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: primaryColor,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: primaryColor.withOpacity(0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            if (resumeUrl != null) {
                              _launchResumeUrl(resumeUrl);
                            } else {
                              _navigateToUpload();
                            }
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'My Resume',
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 19,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _userProfile?['resume_path'] != null
                                    ? _userProfile!['resume_path']
                                        .toString()
                                        .split('/')
                                        .last
                                    : 'No resume uploaded',
                                style: GoogleFonts.poppins(
                                  color: Colors.white70,
                                  fontSize: 16,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          if (_userProfile?['resume_path'] != null) ...[
                            IconButton(
                              icon: const Icon(Icons.file_download_outlined,
                                  color: Colors.white, size: 28),
                              onPressed: () => _launchResumeUrl(resumeUrl!),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.white, size: 28),
                              onPressed: _deleteResume,
                            ),
                          ] else ...[
                            IconButton(
                              icon: const Icon(Icons.upload_file,
                                  color: Colors.white, size: 28),
                              onPressed: _navigateToUpload,
                            ),
                          ]
                        ],
                      ),
                    ],
                  ),
                ),

                SizedBox(height: screenHeight * 0.045),
                // Skills Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Skills',
                        style: GoogleFonts.poppins(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: textColor)),
                    IconButton(
                        icon: Icon(Icons.edit, color: primaryColor),
                        onPressed: _navigateToUpload),
                  ],
                ),
                SizedBox(height: screenHeight * 0.03),
                _buildSkill('Problem Solving', 0.7, primaryColor, textColor,
                    subTextColor),
                SizedBox(height: screenHeight * 0.03),
                _buildSkill('Communication', 0.85, primaryColor, textColor,
                    subTextColor),
                SizedBox(height: screenHeight * 0.05),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkill(String skill, double progress, Color color,
      Color textColor, Color subTextColor) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(skill,
                style: GoogleFonts.poppins(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: textColor)),
            Text('${(progress * 100).toInt()}%',
                style: GoogleFonts.poppins(fontSize: 16, color: subTextColor)),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
              value: progress,
              color: color,
              backgroundColor: subTextColor.withOpacity(0.2),
              minHeight: 8),
        ),
      ],
    );
  }
}
