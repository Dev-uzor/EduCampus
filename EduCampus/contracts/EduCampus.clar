;; EduCampus - Educational Institution Smart Contract
;; Built for Stacks Blockchain in Clarity

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_COURSE_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_ENROLLED (err u102))
(define-constant ERR_NOT_ENROLLED (err u103))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u104))
(define-constant ERR_COURSE_FULL (err u105))
(define-constant ERR_INVALID_PROGRESS (err u106))
(define-constant ERR_NOT_COMPLETED (err u107))

;; Data Variables
(define-data-var next-course-id uint u1)
(define-data-var platform-fee uint u1000000) ;; 1 STX in microSTX

;; Data Maps
;; Course structure
(define-map courses
  { course-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    instructor: principal,
    price: uint,
    max-students: uint,
    current-students: uint,
    duration-weeks: uint,
    created-at: uint,
    is-active: bool
  }
)

;; Student enrollment
(define-map enrollments
  { student: principal, course-id: uint }
  {
    enrolled-at: uint,
    progress: uint, ;; 0-100 percentage
    completed: bool,
    grade: (optional uint), ;; 0-100
    certificate-issued: bool
  }
)

;; Instructor profiles
(define-map instructors
  { instructor: principal }
  {
    name: (string-ascii 50),
    bio: (string-ascii 200),
    verified: bool,
    total-courses: uint,
    rating: uint ;; 0-5 stars * 100 for precision
  }
)

;; Student profiles
(define-map students
  { student: principal }
  {
    name: (string-ascii 50),
    enrolled-courses: uint,
    completed-courses: uint,
    total-certificates: uint
  }
)

;; Course content/modules
(define-map course-modules
  { course-id: uint, module-id: uint }
  {
    title: (string-ascii 100),
    content-hash: (string-ascii 64), ;; IPFS hash
    order: uint,
    is-active: bool
  }
)

;; Student module progress
(define-map module-progress
  { student: principal, course-id: uint, module-id: uint }
  {
    completed: bool,
    completed-at: (optional uint),
    score: (optional uint)
  }
)

;; Public Functions

;; Register as instructor
(define-public (register-instructor (name (string-ascii 50)) (bio (string-ascii 200)))
  (begin
    (map-set instructors
      { instructor: tx-sender }
      {
        name: name,
        bio: bio,
        verified: false,
        total-courses: u0,
        rating: u0
      }
    )
    (ok true)
  )
)

;; Register as student
(define-public (register-student (name (string-ascii 50)))
  (begin
    (map-set students
      { student: tx-sender }
      {
        name: name,
        enrolled-courses: u0,
        completed-courses: u0,
        total-certificates: u0
      }
    )
    (ok true)
  )
)

;; Create a new course
(define-public (create-course 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (price uint)
  (max-students uint)
  (duration-weeks uint))
  (let (
    (course-id (var-get next-course-id))
    (instructor-data (map-get? instructors { instructor: tx-sender }))
  )
    (asserts! (is-some instructor-data) ERR_NOT_AUTHORIZED)
    (map-set courses
      { course-id: course-id }
      {
        title: title,
        description: description,
        instructor: tx-sender,
        price: price,
        max-students: max-students,
        current-students: u0,
        duration-weeks: duration-weeks,
        created-at: burn-block-height,
        is-active: true
      }
    )
    ;; Update instructor's course count
    (match instructor-data
      instructor-info (map-set instructors
        { instructor: tx-sender }
        (merge instructor-info { total-courses: (+ (get total-courses instructor-info) u1) })
      )
      false
    )
    (begin
      (var-set next-course-id (+ course-id u1))
      (ok course-id)
    )
  )
)

;; Add module to course
(define-public (add-course-module 
  (course-id uint)
  (module-id uint)
  (title (string-ascii 100))
  (content-hash (string-ascii 64))
  (order uint))
  (let (
    (course-data (map-get? courses { course-id: course-id }))
  )
    (asserts! (is-some course-data) ERR_COURSE_NOT_FOUND)
    (asserts! (is-eq tx-sender (get instructor (unwrap-panic course-data))) ERR_NOT_AUTHORIZED)
    (map-set course-modules
      { course-id: course-id, module-id: module-id }
      {
        title: title,
        content-hash: content-hash,
        order: order,
        is-active: true
      }
    )
    (ok true)
  )
)

;; Enroll in course
(define-public (enroll-in-course (course-id uint))
  (let (
    (course-data (map-get? courses { course-id: course-id }))
    (existing-enrollment (map-get? enrollments { student: tx-sender, course-id: course-id }))
    (student-data (map-get? students { student: tx-sender }))
  )
    (asserts! (is-some course-data) ERR_COURSE_NOT_FOUND)
    (asserts! (is-none existing-enrollment) ERR_ALREADY_ENROLLED)
    (asserts! (is-some student-data) ERR_NOT_AUTHORIZED)
    
    (let (
      (course (unwrap-panic course-data))
      (student (unwrap-panic student-data))
    )
      (asserts! (get is-active course) ERR_COURSE_NOT_FOUND)
      (asserts! (< (get current-students course) (get max-students course)) ERR_COURSE_FULL)
      
      ;; Process payment if course has a price
      (if (> (get price course) u0)
        (begin
          (try! (stx-transfer? (get price course) tx-sender (get instructor course)))
          (try! (stx-transfer? (var-get platform-fee) tx-sender CONTRACT_OWNER))
        )
        true
      )
      
      ;; Create enrollment
      (map-set enrollments
        { student: tx-sender, course-id: course-id }
        {
          enrolled-at: burn-block-height,
          progress: u0,
          completed: false,
          grade: none,
          certificate-issued: false
        }
      )
      
      ;; Update course student count
      (map-set courses
        { course-id: course-id }
        (merge course { current-students: (+ (get current-students course) u1) })
      )
      
      ;; Update student enrolled courses count
      (map-set students
        { student: tx-sender }
        (merge student { enrolled-courses: (+ (get enrolled-courses student) u1) })
      )
      
      (ok true)
    )
  )
)

;; Update student progress
(define-public (update-progress (course-id uint) (progress uint))
  (let (
    (enrollment-data (map-get? enrollments { student: tx-sender, course-id: course-id }))
  )
    (asserts! (is-some enrollment-data) ERR_NOT_ENROLLED)
    (asserts! (<= progress u100) ERR_INVALID_PROGRESS)
    
    (let (
      (enrollment (unwrap-panic enrollment-data))
      (is-completed (>= progress u100))
    )
      (map-set enrollments
        { student: tx-sender, course-id: course-id }
        (merge enrollment { 
          progress: progress,
          completed: is-completed
        })
      )
      
      ;; If course completed, update student stats
      (if (and is-completed (not (get completed enrollment)))
        (let (
          (student-data (unwrap-panic (map-get? students { student: tx-sender })))
        )
          (map-set students
            { student: tx-sender }
            (merge student-data { 
              completed-courses: (+ (get completed-courses student-data) u1) 
            })
          )
        )
        true
      )
      
      (ok true)
    )
  )
)

;; Complete module
(define-public (complete-module (course-id uint) (module-id uint) (score uint))
  (let (
    (enrollment-data (map-get? enrollments { student: tx-sender, course-id: course-id }))
    (module-data (map-get? course-modules { course-id: course-id, module-id: module-id }))
  )
    (asserts! (is-some enrollment-data) ERR_NOT_ENROLLED)
    (asserts! (is-some module-data) ERR_COURSE_NOT_FOUND)
    (asserts! (<= score u100) ERR_INVALID_PROGRESS)
    
    (map-set module-progress
      { student: tx-sender, course-id: course-id, module-id: module-id }
      {
        completed: true,
        completed-at: (some burn-block-height),
        score: (some score)
      }
    )
    (ok true)
  )
)

;; Issue certificate
(define-public (issue-certificate (student principal) (course-id uint) (grade uint))
  (let (
    (course-data (map-get? courses { course-id: course-id }))
    (enrollment-data (map-get? enrollments { student: student, course-id: course-id }))
  )
    (asserts! (is-some course-data) ERR_COURSE_NOT_FOUND)
    (asserts! (is-some enrollment-data) ERR_NOT_ENROLLED)
    (asserts! (is-eq tx-sender (get instructor (unwrap-panic course-data))) ERR_NOT_AUTHORIZED)
    
    (let (
      (enrollment (unwrap-panic enrollment-data))
      (student-data (unwrap-panic (map-get? students { student: student })))
    )
      (asserts! (get completed enrollment) ERR_NOT_COMPLETED)
      (asserts! (<= grade u100) ERR_INVALID_PROGRESS)
      
      ;; Update enrollment with grade and certificate
      (map-set enrollments
        { student: student, course-id: course-id }
        (merge enrollment { 
          grade: (some grade),
          certificate-issued: true
        })
      )
      
      ;; Update student certificate count
      (map-set students
        { student: student }
        (merge student-data { 
          total-certificates: (+ (get total-certificates student-data) u1) 
        })
      )
      
      (ok true)
    )
  )
)

;; Admin function to verify instructor
(define-public (verify-instructor (instructor principal))
  (let (
    (instructor-data (map-get? instructors { instructor: instructor }))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (is-some instructor-data) ERR_NOT_AUTHORIZED)
    
    (map-set instructors
      { instructor: instructor }
      (merge (unwrap-panic instructor-data) { verified: true })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get course details
(define-read-only (get-course (course-id uint))
  (map-get? courses { course-id: course-id })
)

;; Get enrollment details
(define-read-only (get-enrollment (student principal) (course-id uint))
  (map-get? enrollments { student: student, course-id: course-id })
)

;; Get instructor profile
(define-read-only (get-instructor (instructor principal))
  (map-get? instructors { instructor: instructor })
)

;; Get student profile
(define-read-only (get-student (student principal))
  (map-get? students { student: student })
)

;; Get course module
(define-read-only (get-course-module (course-id uint) (module-id uint))
  (map-get? course-modules { course-id: course-id, module-id: module-id })
)

;; Get module progress
(define-read-only (get-module-progress (student principal) (course-id uint) (module-id uint))
  (map-get? module-progress { student: student, course-id: course-id, module-id: module-id })
)

;; Check if student is enrolled
(define-read-only (is-enrolled (student principal) (course-id uint))
  (is-some (map-get? enrollments { student: student, course-id: course-id }))
)

;; Get next course ID
(define-read-only (get-next-course-id)
  (var-get next-course-id)
)

;; Get platform fee
(define-read-only (get-platform-fee)
  (var-get platform-fee)
)