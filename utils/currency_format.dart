String formatRupiah(int amount) {
  final text = amount.toString();
  final result = StringBuffer();

  int counter = 0;

  for (int i = text.length - 1; i >= 0; i--) {
    result.write(text[i]);
    counter++;

    if (counter == 3 && i != 0) {
      result.write('.');
      counter = 0;
    }
  }

  final formatted = result.toString().split('').reversed.join();

  return 'Rp $formatted';
}
