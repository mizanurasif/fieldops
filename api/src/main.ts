// Loads api/.env into process.env. Must stay the first import.
import 'dotenv/config';
import { ConsoleLogger } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule, ObserveInstrument } from './app.module.js';
import { requestLogger } from './common/request-logger.js';

const isProduction = process.env.NODE_ENV === 'production';

async function bootstrap() {
  const app = await NestFactory.create(AppModule, {
    instrument: ObserveInstrument,
    logger: new ConsoleLogger({
      prefix: 'FieldOps',
      // Readable text while developing, JSON for log tools in production.
      json: isProduction,
      logLevels: isProduction
        ? ['fatal', 'error', 'warn', 'log']
        : ['fatal', 'error', 'warn', 'log', 'debug', 'verbose'],
    }),
  });
  app.use(requestLogger);
  if (!isProduction) {
    // Lets the Flutter web app call the API from Chrome. Any port, because
    // `flutter run -d chrome` picks a random one each time.
    app.enableCors({ origin: /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/ });
  }
  await app.listen(process.env.PORT ?? 3000);
}
await bootstrap();
