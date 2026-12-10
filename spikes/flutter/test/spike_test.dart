import 'package:flutter_test/flutter_test.dart';
import 'package:lifecoach_spike/amplitude.dart';
import 'package:lifecoach_spike/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('levelFromDbfs recorta a 0..1', () {
    expect(levelFromDbfs(-160), 0);
    expect(levelFromDbfs(double.negativeInfinity), 0);
    expect(levelFromDbfs(-22.5), closeTo(0.5, 1e-9));
    expect(levelFromDbfs(0), 1);
  });

  testWidgets('muestra el núcleo, el orbe y la gráfica sin el asset de Rive', (tester) async {
    tester.view.physicalSize = const Size(1080, 3000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SpikeApp());
    await tester.pump();

    expect(find.bySemanticsLabel(RegExp('Núcleo con 4 nodos')), findsOneWidget);
    expect(find.byType(Slider), findsNWidgets(4));
    expect(find.text('Hablar'), findsOneWidget);
    expect(find.bySemanticsLabel('Actividad de los últimos 14 días'), findsOneWidget);
  });
}
