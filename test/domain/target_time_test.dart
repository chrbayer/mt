import 'package:flutter_test/flutter_test.dart';
import 'package:mathe_trainer/domain/lesson.dart';

void main() {
  // Bolts are worked out from the stored times every time they are shown, so
  // a target must never go down: children would lose bolts they have.
  test('the bolt targets of the harder lessons', () {
    int target(String id) => lessonById(id).targetMsPerTask;

    expect(target('mul_two_digit'), 10500);
    expect(target('div_two_digit'), 10500);
    expect(target('clock_24'), 10000);
    expect(target('mul_tens'), 7000);
    expect(target('clock_half'), 8000);
  });

  // Every lesson that existed before 2.19.0, at the value it had then.
  test('no existing target moved', () {
    for (final MapEntry(key: id, value: ms) in _pinned.entries) {
      expect(lessonById(id).targetMsPerTask, ms, reason: id);
    }
  });

  test('the targets of the lessons added in 2.19.0', () {
    expect({for (final id in _added.keys) id: lessonById(id).targetMsPerTask},
        _added);
  });

  test('the targets of the written lessons added in 2.20.0', () {
    expect(
        {for (final id in _written.keys) id: lessonById(id).targetMsPerTask},
        _written);
  });

  test('the targets of the money lessons added in 2.21.0', () {
    expect({for (final id in _money.keys) id: lessonById(id).targetMsPerTask},
        _money);
  });

  test('the targets of the written times and divided lessons of 2.23.0', () {
    expect({for (final id in _mulDiv.keys) id: lessonById(id).targetMsPerTask},
        _mulDiv);
    expect(
        _pinned.length +
            _added.length +
            _written.length +
            _money.length +
            _mulDiv.length,
        lessonCatalog.length);
  });
}

const _mulDiv = {
  'written_mul_plain': 12000,
  'written_mul_one': 15000,
  'written_mul_more': 19000,
  'written_mul_zero': 16000,
  'written_mul_big': 25000,
  'written_div_plain': 12000,
  'written_div_carry': 20000,
  'written_div_first': 20000,
  'written_div_zero': 20000,
  'written_div_rest': 26000,
  'written_div_big': 30000,
  'written_mul_div_mixed': 20000,
};

const _money = {
  'money_count_cents': 10000,
  'money_count_euros': 9000,
  'money_count_mixed': 14000,
  'money_whole': 9000,
  'money_comma': 8000,
  'money_fill': 14000,
  'money_estimate': 12000,
  'money_shopping': 15000,
  'money_price_list': 22000,
};

const _added = {
  'round_to_tens': 5000,
  'round_to_hundreds': 5000,
  'round_mixed': 6000,
  'estimate_add_tens': 10000,
  'estimate_sub_tens': 10000,
  'estimate_add_hundreds': 8000,
  'estimate_sub_hundreds': 8000,
  'add_10000_carry': 15000,
  'sub_10000_borrow': 16000,
  'square_numbers': 7000,
  'time_h_min': 12000,
  'time_min_s': 12000,
  'time_mixed': 14000,
  'span_minutes': 12000,
  'span_hours': 16000,
  'span_end': 16000,
  'length_m_cm': 8000,
  'length_cm_mm': 8000,
  'length_km_m': 8000,
  'length_mixed': 10000,
  'weight_kg_g': 8000,
  'weight_t_kg': 8000,
};

const _written = {
  'written_add_plain': 10000,
  'written_add_one': 12000,
  'written_add_two': 14000,
  'written_add_three': 20000,
  'written_sub_plain': 10000,
  'written_sub_one': 13000,
  'written_sub_two': 16000,
  'written_sub_zero': 16000,
  'written_mixed': 15000,
  'written_add_10000': 18000,
  'written_sub_10000': 20000,
};

const _pinned = {
    'count_pictures': 0,
    'count_pictures_cloud': 0,
    'count_dice': 0,
    'compare_more': 0,
    'compare_more_cloud': 0,
    'count_next': 0,
    'bees_add': 0,
    'bees_add_cloud': 0,
    'dice_add': 0,
    'add_to_six': 0,
    'sub_to_six': 0,
    'calc_to_six': 0,
    'partners_of_ten': 2100,
    'add_10': 3000,
    'sub_10': 3000,
    'add_10_gap': 3900,
    'sub_10_gap': 3900,
    'mix_10': 3300,
    'add_20_plain': 4000,
    'add_20_carry': 4600,
    'sub_20_plain': 4000,
    'sub_20_borrow': 4600,
    'add_20_gap': 5200,
    'sub_20_gap': 5200,
    'mix_20': 4400,
    'add_100_plain': 6000,
    'add_100_carry': 6900,
    'sub_100_plain': 6000,
    'sub_100_borrow': 6900,
    'add_100_gap': 7800,
    'sub_100_gap': 7800,
    'mix_100': 6600,
    'place_value_100': 7200,
    'add_1000_plain': 9000,
    'add_1000_carry': 10400,
    'sub_1000_plain': 9000,
    'sub_1000_borrow': 10400,
    'add_1000_gap': 11700,
    'sub_1000_gap': 11700,
    'mix_1000': 9900,
    'place_value_1000': 10800,
    'round_thousands': 7300,
    'round_hundreds': 9700,
    'round_gap': 9400,
    'place_value_10000': 13200,
    'add_sub_10000_plain': 12100,
    'times_2': 3400,
    'times_5': 3400,
    'times_10': 3400,
    'times_3': 4000,
    'times_4': 4000,
    'times_6': 4000,
    'times_7': 4000,
    'times_8': 4000,
    'times_9': 4000,
    'times_all': 4400,
    'div_by_2': 4300,
    'div_by_5': 4300,
    'div_by_10': 4300,
    'div_by_3': 5000,
    'div_by_4': 5000,
    'div_by_6': 5000,
    'div_by_7': 5000,
    'div_by_8': 5000,
    'div_by_9': 5000,
    'div_plain': 5500,
    'div_remainder': 9800,
    'times_gap': 9100,
    'div_gap': 9100,
    'mul_tens': 7000,
    'mul_two_digit': 10500,
    'div_two_digit': 10500,
    'mul_div_mixed': 7000,
    'punkt_vor_strich': 10500,
    'clock_half': 8000,
    'clock_quarter': 8000,
    'clock_five': 8000,
    'clock_24': 10000,
    'clock_words': 10400,
    'money_add': 9600,
    'money_sub': 9600,
    'money_compose': 16000,
    'money_change': 9600,
};
