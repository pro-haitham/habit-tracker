import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/habit.dart';

class PdfExportService {
  static Future<void> exportAndPrintMonth({
    required String monthDisplay,
    required Map<int, List<Habit>> weeklyHabits,
    required String notes,
  }) async {
    final pdf = pw.Document();

    const primaryColor = PdfColor.fromInt(0xFF3D2E28);

    final weekColors = {
      1: PdfColor.fromInt(0xFFE07A85),
      2: PdfColor.fromInt(0xFF68B3A0),
      3: PdfColor.fromInt(0xFFC28C2C),
      4: PdfColor.fromInt(0xFF3E6399),
      5: PdfColor.fromInt(0xFF8B7BB8),
    };

    final days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        header: (pw.Context context) {
          return pw.Container(
            margin: const pw.EdgeInsets.only(bottom: 12),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'habit tracker',
                  style: pw.TextStyle(
                    fontSize: 22,
                    fontWeight: pw.FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                pw.Text(
                  'Month: $monthDisplay',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          );
        },
        build: (pw.Context context) {
          return [
            ...weeklyHabits.entries.map((entry) {
              final weekNum = entry.key;
              final habits = entry.value;
              final borderColor = weekColors[weekNum] ?? primaryColor;

              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Week Header Pill
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: borderColor, width: 1.5),
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
                      ),
                      child: pw.Row(
                        children: [
                          pw.Expanded(
                            child: pw.Text(
                              'Week $weekNum',
                              style: pw.TextStyle(
                                fontSize: 11,
                                fontWeight: pw.FontWeight.bold,
                                color: primaryColor,
                              ),
                            ),
                          ),
                          pw.Row(
                            children: days.map((day) {
                              return pw.SizedBox(
                                width: 22,
                                child: pw.Center(
                                  child: pw.Text(
                                    day,
                                    style: const pw.TextStyle(
                                      fontSize: 8.5,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    // Habits Rows
                    ...habits.map((habit) {
                      return pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                        child: pw.Row(
                          children: [
                            pw.Expanded(
                              child: pw.Container(
                                padding: const pw.EdgeInsets.only(bottom: 1.5),
                                decoration: const pw.BoxDecoration(
                                  border: pw.Border(
                                    bottom: pw.BorderSide(color: primaryColor, width: 0.5),
                                  ),
                                ),
                                child: pw.Text(
                                  habit.weeklyTarget < 7
                                      ? '${habit.habitName} (${habit.weeklyTarget}x)'
                                      : habit.habitName,
                                  style: const pw.TextStyle(
                                    fontSize: 10,
                                    color: primaryColor,
                                  ),
                                ),
                              ),
                            ),
                            pw.SizedBox(width: 6),
                            pw.Row(
                              children: List.generate(7, (i) {
                                final state = habit.completions[i];
                                final isDone = (state == 1);
                                final isSkipped = (state == 2);

                                return pw.Container(
                                  width: 22,
                                  child: pw.Center(
                                    child: pw.Container(
                                      width: 12,
                                      height: 12,
                                      decoration: pw.BoxDecoration(
                                        shape: pw.BoxShape.circle,
                                        color: isDone ? borderColor : PdfColors.white,
                                        border: pw.Border.all(color: primaryColor, width: 0.8),
                                      ),
                                      child: isSkipped
                                          ? pw.Center(
                                              child: pw.Container(
                                                width: 7,
                                                height: 1,
                                                color: primaryColor,
                                              ),
                                            )
                                          : null,
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              );
            }),
            if (notes.isNotEmpty) ...[
              pw.SizedBox(height: 8),
              pw.Text(
                'Notes:',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: primaryColor, width: 0.8),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Text(
                  notes,
                  style: const pw.TextStyle(fontSize: 9.5, color: primaryColor),
                ),
              ),
            ],
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'habit_tracker_$monthDisplay.pdf',
    );
  }
}
