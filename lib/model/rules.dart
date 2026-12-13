bool canProceedWithMoney({required int tuition, required int scholarship}) {
  return tuition > 0 && scholarship >= 0 && scholarship <= tuition;
}

double lateKeptRatio({required int minutesLate, required int classMinutes}) {
  if (classMinutes <= 0) return 1.0;
  return (1 - minutesLate.clamp(0, classMinutes) / classMinutes).toDouble();
}

const minutesPerPeriod = 50;

const lateSuggestAfterMinutes = 10;
