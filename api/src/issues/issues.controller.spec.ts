import { Test, TestingModule } from '@nestjs/testing';
import { getDrizzleToken } from '@nestjs/drizzle';
import { IssuesController } from './issues.controller.js';
import { IssuesService } from './issues.service.js';

describe('IssuesController', () => {
  let controller: IssuesController;

  beforeEach(async () => {
    const module: TestingModule = await Test.createTestingModule({
      controllers: [IssuesController],
      // An empty stand-in for the database, so the test needs no Postgres.
      providers: [IssuesService, { provide: getDrizzleToken(), useValue: {} }],
    }).compile();

    controller = module.get<IssuesController>(IssuesController);
  });

  it('should be defined', () => {
    expect(controller).toBeDefined();
  });
});
