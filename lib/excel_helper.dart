import 'package:excel/excel.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';

// Sealed class for result handling
sealed class ExcelReadResult {}

final class ExcelReadSuccess extends ExcelReadResult {
  final List<Student> students;
  ExcelReadSuccess({required this.students});
}

final class ExcelReadError extends ExcelReadResult {
  final String message;
  ExcelReadError({required this.message});
}

final class ExcelReadEmpty extends ExcelReadResult {}

// Student model class with marks, total, grade, and remark
class Student {
  final String name;
  final double marks;
  final double total;
  final String grade;
  final String remark;

  Student({
    required this.name,
    required this.marks,
    required this.total,
    required this.grade,
    required this.remark
  });
}

// Abstract reader interface
abstract class ExcelReader {
  Future<ExcelReadResult> readStudents(String filePath);
}

// Concrete implementation using excel package
class ExcelPackageReader implements ExcelReader {
  final FileSystem _fileSystem;

  ExcelPackageReader({FileSystem? fileSystem})
      : _fileSystem = fileSystem ?? const LocalFileSystem();

  @override
  Future<ExcelReadResult> readStudents(String filePath) async {
    try {
      final file = _fileSystem.file(filePath);

      if (!await file.exists()) {
        return ExcelReadError(message: 'File not found: $filePath');
      }

      final bytes = await file.readAsBytes();
      final excel = Excel.decodeBytes(bytes);

      if (excel.tables.isEmpty) {
        return ExcelReadEmpty();
      }

      final sheet = excel.tables.values.first;
      if (sheet.rows.isEmpty) {
        return ExcelReadEmpty();
      }

      // Parse students (assuming first row is header)
      final students = <Student>[];
      for (var i = 1; i < sheet.rows.length; i++) {
        final row = sheet.rows[i];
        if (row.length >= 2) {
          final name = row[0]?.value?.toString() ?? '';
          final marks = double.tryParse(row[1]?.value?.toString() ?? '0') ?? 0.0;

          // Calculate grade and remark based on marks
          final grade = _calculateGrade(marks);
          final remark = _calculateRemark(marks);

          students.add(Student(
            name: name,
            marks: marks,
            total: marks, // total is same as marks in this implementation
            grade: grade,
            remark: remark,
          ));
        }
      }

      if (students.isEmpty) {
        return ExcelReadEmpty();
      }

      return ExcelReadSuccess(students: students);
    } catch (e) {
      return ExcelReadError(message: 'Error reading file: $e');
    }
  }

  // Helper method to calculate grade based on marks
  String _calculateGrade(double marks) {
    if (marks >= 90) return 'A+';
    if (marks >= 80) return 'A';
    if (marks >= 75) return 'B+';
    if (marks >= 70) return 'B';
    if (marks >= 65) return 'C+';
    if (marks >= 60) return 'C';
    if (marks >= 50) return 'D';
    if (marks >= 40) return 'E';
    return 'F';
  }

  // Helper method to calculate remark based on marks
  String _calculateRemark(double marks) {
    if (marks >= 90) return 'Excellent';
    if (marks >= 75) return 'Very Good';
    if (marks >= 60) return 'Good';
    if (marks >= 50) return 'Satisfactory';
    if (marks >= 40) return 'Pass';
    return 'Fail - Needs Improvement';
  }
}

// Abstract writer interface
abstract class ExcelWriter {
  Future<bool> writeResults(String filePath, List<Student> students);
}

// Concrete implementation using excel package
class ExcelPackageWriter implements ExcelWriter {
  final FileSystem _fileSystem;

  ExcelPackageWriter({FileSystem? fileSystem})
      : _fileSystem = fileSystem ?? const LocalFileSystem();

  @override
  Future<bool> writeResults(String filePath, List<Student> students) async {
    try {
      final excel = Excel.createExcel();
      final sheet = excel['Student Results'];

      // Add headers with all columns
      sheet.appendRow([
        TextCellValue('Name'),
        TextCellValue('Marks'),
        TextCellValue('Total'),
        TextCellValue('Grade'),
        TextCellValue('Remark'),
      ]);

      // Style the header row
      for (var col = 0; col < 5; col++) {
        final cell = sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: col,
          rowIndex: 0,
        ));
        cell.cellStyle = CellStyle(
          bold: true,

        );
      }

      // Add student data with calculated grades and remarks
      for (var student in students) {
        sheet.appendRow([
          TextCellValue(student.name),
          DoubleCellValue(student.marks),
          DoubleCellValue(student.total),
          TextCellValue(student.grade),
          TextCellValue(student.remark),
        ]);

        // Apply color coding based on grade
        final rowIndex = sheet.rows.length - 1;
        final gradeCell = sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 3,
          rowIndex: rowIndex,
        ));

        // Color code the grade cell based on performance
        if (student.marks >= 75) {
          gradeCell.cellStyle = CellStyle(

          );
        } else if (student.marks >= 60) {
          gradeCell.cellStyle = CellStyle(

          );
        } else if (student.marks >= 40) {
          gradeCell.cellStyle = CellStyle(

          );
        } else {
          gradeCell.cellStyle = CellStyle(

          );
        }
      }

      // Add summary statistics at the bottom
      if (students.isNotEmpty) {
        // Add a blank row
        sheet.appendRow([TextCellValue('')]);

        // Calculate statistics
        final totalMarks = students.fold(0.0, (sum, student) => sum + student.marks);
        final averageMarks = totalMarks / students.length;
        final highestMarks = students.map((s) => s.marks).reduce((a, b) => a > b ? a : b);
        final lowestMarks = students.map((s) => s.marks).reduce((a, b) => a < b ? a : b);

        // Add summary header
        sheet.appendRow([TextCellValue('SUMMARY')]);
        final summaryRowIndex = sheet.rows.length - 1;
        final summaryCell = sheet.cell(CellIndex.indexByColumnRow(
          columnIndex: 0,
          rowIndex: summaryRowIndex,
        ));
        summaryCell.cellStyle = CellStyle(bold: true);

        // Add statistics
        sheet.appendRow([
          TextCellValue('Total Students:'),
          TextCellValue('${students.length}'),
        ]);
        sheet.appendRow([
          TextCellValue('Average Marks:'),
          DoubleCellValue(averageMarks),
        ]);
        sheet.appendRow([
          TextCellValue('Highest Marks:'),
          DoubleCellValue(highestMarks),
        ]);
        sheet.appendRow([
          TextCellValue('Lowest Marks:'),
          DoubleCellValue(lowestMarks),
        ]);

        // Add grade distribution
        sheet.appendRow([TextCellValue('')]);
        sheet.appendRow([TextCellValue('Grade Distribution:')]);

        final gradeCount = <String, int>{};
        for (var student in students) {
          gradeCount[student.grade] = (gradeCount[student.grade] ?? 0) + 1;
        }

        gradeCount.forEach((grade, count) {
          sheet.appendRow([
            TextCellValue(grade),
            TextCellValue('$count student${count > 1 ? 's' : ''}'),
          ]);
        });
      }

      // Auto-size columns (basic implementation)
      for (var col = 0; col < 5; col++) {
        int maxWidth = 0;
        for (var row = 0; row < sheet.rows.length; row++) {
          final cell = sheet.cell(CellIndex.indexByColumnRow(
            columnIndex: col,
            rowIndex: row,
          ));
          final value = cell.value?.toString() ?? '';
          if (value.length > maxWidth) {
            maxWidth = value.length;
          }
        }
        // Set column width (you might need to adjust based on your Excel package version)
        sheet.setColumnWidth(col, (maxWidth + 2) * 256); // Approximate width in Excel units
      }

      // Save file
      final file = _fileSystem.file(filePath);
      final bytes = excel.encode();
      if (bytes != null) {
        await file.writeAsBytes(bytes);
        print('File saved successfully at: ${file.path}');
        return true;
      }
      return false;
    } catch (e) {
      print('Error writing file: $e');
      return false;
    }
  }
}