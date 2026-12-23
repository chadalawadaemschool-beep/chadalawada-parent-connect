/// Central configuration for Chadalawada EM School – Parent Connect App.
///
/// Update school contact details, academic years, and authorized staff numbers
/// here (or override authorized teachers dynamically in Firestore under
/// `authorized_staff/{e164Phone}`).
class SchoolConfig {
  SchoolConfig._();

  static const String appName = 'Chadalawada EM School – Parent Connect';
  static const String shortAppName = 'Parent Connect';
  static const String schoolName = 'Chadalawada EM School';
  static const String schoolTagline = 'Excellence in Education & Character';

  /// Official school WhatsApp number (human-readable & digits-only E.164 without '+').
  static const String officialWhatsAppDisplay = '+91 7075387543';
  static const String officialWhatsAppDigits = '917075387543';

  /// Configurable contact details (replace placeholders with official info).
  static const String schoolPhoneDisplay = '+91 7075387543';
  static const String schoolPhoneDial = '+917075387543';
  static const String schoolEmail = 'office@chadalawadaemschool.edu.in';
  static const String schoolAddress =
      'Chadalawada English Medium School\nVenkatarayapuram - 534 218';
  static const String schoolWebsite = 'https://chadalawadaemschool.edu.in';
  static const bool schoolWebsiteConfigured = false;

  /// Default country code for 10-digit Indian mobile numbers.
  static const String defaultCountryCode = '+91';

  /// Logo asset path bundled in pubspec.yaml.
  static const String logoAssetPath = 'assets/images/school_logo.png';

  /// Official dropdown classes.
  static const List<String> classes = [
    'Nursery',
    'LKG',
    'UKG',
    'Class 1',
    'Class 2',
    'Class 3',
    'Class 4',
    'Class 5',
    'Class 6',
    'Class 7',
    'Class 8',
    'Class 9',
    'Class 10',
  ];

  /// Optional sections.
  static const List<String> sections = ['A', 'B', 'C', 'D'];

  /// Staff leave dropdown options (Teacher / Staff / Admin Portal).
  static const List<String> staffDesignations = [
    'Teacher',
    'Class Teacher',
    'Subject Teacher',
    'Non-Teaching Staff',
    'Office Staff',
    'Admin',
    'Principal',
    'Other',
  ];

  static const List<String> staffLeaveTypes = [
    'Casual Leave (CL)',
    'Sick / Medical Leave',
    'Emergency Leave',
    'Earned Leave',
    'Maternity / Paternity Leave',
    'Duty / Official Leave',
    'Half-Day Leave',
    'Other',
  ];

  /// Official complaint subjects required by the school.
  static const List<String> complaintSubjects = [
    'Academic Issues',
    'Teacher Related Complaint',
    'Student Behaviour',
    'Transportation Issues',
    'School Facilities',
    'Fee Related Issues',
    'Attendance Issues',
    'Safety and Security',
    'Communication Issues',
    'Other',
  ];

  /// Admission dropdown options.
  static const List<String> genders = ['Male', 'Female', 'Other'];
  static const List<String> bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];
  static const List<String> admissionTypes = ['New Admission', 'Transfer'];
  static const List<String> casteCategories = [
    'General / OC',
    'BC-A',
    'BC-B',
    'BC-C',
    'BC-D',
    'BC-E',
    'SC',
    'ST',
    'EWS',
    'Prefer not to disclose',
  ];
  static const List<String> academicYears = [
    '2025-2026',
    '2026-2027',
    '2027-2028',
    '2028-2029',
  ];
  static const String defaultAcademicYear = '2026-2027';

  static const List<String> admissionDocumentsChecklist = [
    'Birth Certificate Copy',
    'Transfer Certificate (TC)',
    'Previous Class Progress Report',
    'Student Passport Size Photos',
    'Parent Address Proof',
    'Aadhaar Copy (Optional / With Consent)',
    'Caste Certificate (If Applicable)',
    'Medical / Immunization Record',
  ];

  /// Authorized staff directory fallback used ONLY in local Setup/Demo mode
  /// or as a bootstrap hint before Firestore `authorized_staff` is populated.
  /// In production Firebase mode, authorization MUST come from Firestore
  /// (`authorized_staff/{phone}`) and Firebase Security Rules.
  static const List<AuthorizedStaffSeed> demoAuthorizedStaff = [
    AuthorizedStaffSeed(
      phone: '+919000000001',
      name: 'Admissions Teacher (Demo)',
      teacherId: 'CEM-T001',
      role: 'teacher',
    ),
    AuthorizedStaffSeed(
      phone: '+919000000002',
      name: 'School Admin (Demo)',
      teacherId: 'CEM-A001',
      role: 'admin',
    ),
  ];

  /// Fixed OTP used strictly in local Setup/Demo mode when Firebase is not configured.
  static const String demoOtpCode = '123456';

  /// Official admission declaration text printed on the A4 PDF.
  static const String admissionDeclaration =
      'I hereby declare that the information provided above is true and correct to the best of my knowledge. I agree to follow the rules and regulations of Chadalawada EM School.';
}

class AuthorizedStaffSeed {
  const AuthorizedStaffSeed({
    required this.phone,
    required this.name,
    required this.teacherId,
    required this.role,
  });

  final String phone;
  final String name;
  final String teacherId;
  final String role; // 'teacher' | 'admin'
}
