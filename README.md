# EduCampus Smart Contract

A comprehensive educational platform smart contract built on the Stacks blockchain using Clarity. EduCampus enables the creation of virtual classrooms and learning environments with decentralized course management, student enrollment, progress tracking, and certification.

## Features

### 🎓 Core Educational Features
- **Course Creation**: Instructors can create courses with customizable pricing, capacity, and duration
- **Module-Based Learning**: Organize course content into modules with IPFS hash storage
- **Student Enrollment**: Secure enrollment system with STX payment processing
- **Progress Tracking**: Real-time student progress monitoring (0-100%)
- **Certification System**: Instructor-issued certificates with grades upon course completion

### 👨‍🏫 Instructor Management
- **Profile Registration**: Instructors can create detailed profiles with bio and credentials
- **Verification System**: Admin-controlled instructor verification for trust and credibility
- **Course Analytics**: Track total courses created and instructor ratings
- **Revenue Collection**: Direct STX payments from students to instructors

### 👨‍🎓 Student Management
- **Student Profiles**: Comprehensive student profiles with learning statistics
- **Enrollment History**: Track all enrolled and completed courses
- **Certificate Collection**: Digital certificate portfolio with completion records
- **Module Progress**: Detailed tracking of individual module completions and scores

### 💰 Payment & Economics
- **Flexible Pricing**: Instructors set their own course prices in STX
- **Platform Fees**: Configurable platform fees for sustainability
- **Secure Payments**: Native STX transfers with automatic fee distribution
- **Free Courses**: Support for both paid and free educational content

## Smart Contract Architecture

### Data Structures

#### Courses
```clarity
{
  title: string,
  description: string,
  instructor: principal,
  price: uint,
  max-students: uint,
  current-students: uint,
  duration-weeks: uint,
  created-at: uint,
  is-active: bool
}
```

#### Enrollments
```clarity
{
  enrolled-at: uint,
  progress: uint,        // 0-100 percentage
  completed: bool,
  grade: optional uint,  // 0-100
  certificate-issued: bool
}
```

#### Course Modules
```clarity
{
  title: string,
  content-hash: string,  // IPFS hash
  order: uint,
  is-active: bool
}
```

## Public Functions

### Instructor Functions

#### `register-instructor`
```clarity
(register-instructor (name (string-ascii 50)) (bio (string-ascii 200)))
```
Register as an instructor on the platform.

#### `create-course`
```clarity
(create-course title description price max-students duration-weeks)
```
Create a new course with specified parameters.

#### `add-course-module`
```clarity
(add-course-module course-id module-id title content-hash order)
```
Add educational modules to an existing course.

#### `issue-certificate`
```clarity
(issue-certificate student course-id grade)
```
Issue completion certificates to students with grades.

### Student Functions

#### `register-student`
```clarity
(register-student (name (string-ascii 50)))
```
Register as a student on the platform.

#### `enroll-in-course`
```clarity
(enroll-in-course course-id)
```
Enroll in a course with automatic payment processing.

#### `update-progress`
```clarity
(update-progress course-id progress)
```
Update learning progress for a specific course.

#### `complete-module`
```clarity
(complete-module course-id module-id score)
```
Mark individual modules as completed with scores.

### Admin Functions

#### `verify-instructor`
```clarity
(verify-instructor instructor)
```
Verify instructor credentials (contract owner only).

## Read-Only Functions

- `get-course(course-id)` - Retrieve course details
- `get-enrollment(student, course-id)` - Get enrollment information
- `get-instructor(instructor)` - Fetch instructor profile
- `get-student(student)` - Retrieve student profile
- `get-course-module(course-id, module-id)` - Get module details
- `get-module-progress(student, course-id, module-id)` - Check module completion
- `is-enrolled(student, course-id)` - Check enrollment status

## Error Codes

| Code | Description |
|------|-------------|
| u100 | ERR_NOT_AUTHORIZED - User lacks required permissions |
| u101 | ERR_COURSE_NOT_FOUND - Course doesn't exist |
| u102 | ERR_ALREADY_ENROLLED - Student already enrolled |
| u103 | ERR_NOT_ENROLLED - Student not enrolled in course |
| u104 | ERR_INSUFFICIENT_PAYMENT - Payment amount too low |
| u105 | ERR_COURSE_FULL - Course has reached maximum capacity |
| u106 | ERR_INVALID_PROGRESS - Progress value out of range |
| u107 | ERR_NOT_COMPLETED - Course not completed yet |

## Deployment

### Prerequisites
- Stacks blockchain node access
- Clarinet CLI tool for testing and deployment
- STX tokens for deployment and testing

### Deploy to Testnet
```bash
clarinet deploy --testnet
```

### Deploy to Mainnet
```bash
clarinet deploy --mainnet
```

## Usage Examples

### Creating a Course
```clarity
;; Register as instructor first
(contract-call? .educampus register-instructor "Dr. Smith" "Computer Science Professor")

;; Create a course (price in microSTX)
(contract-call? .educampus create-course 
  "Blockchain Fundamentals" 
  "Learn the basics of blockchain technology" 
  u5000000  ;; 5 STX
  u50       ;; Max 50 students
  u8)       ;; 8 weeks duration
```

### Student Enrollment
```clarity
;; Register as student
(contract-call? .educampus register-student "Alice Johnson")

;; Enroll in course (course ID 1)
(contract-call? .educampus enroll-in-course u1)
```

### Tracking Progress
```clarity
;; Update overall course progress to 75%
(contract-call? .educampus update-progress u1 u75)

;; Complete a specific module with score
(contract-call? .educampus complete-module u1 u3 u95)
```

## Integration with Frontend

The contract is designed to work seamlessly with web3 frontends:

- **Stacks.js**: Use for wallet integration and contract calls
- **IPFS**: Store course content and reference via content hashes
- **React/Vue/Angular**: Build interactive learning interfaces
- **Web3 Wallets**: Hiro Wallet, Xverse for user authentication

## Security Features

- **Access Control**: Role-based permissions for instructors, students, and admins
- **Payment Security**: Native STX transfers with automatic validation
- **Data Integrity**: Immutable course and progress records on-chain
- **Enrollment Limits**: Prevent overcrowding and maintain quality
- **Verification System**: Admin-controlled instructor verification

## Future Enhancements

- **NFT Certificates**: Issue certificates as NFTs for better portability
- **Governance Token**: Platform governance through native tokens
- **Rating System**: Student ratings and reviews for courses
- **Scholarship Programs**: Smart contract-based scholarship distribution
- **Multi-language Support**: Internationalization for global reach

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Submit a pull request

## License

MIT License - see LICENSE file for details