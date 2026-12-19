import { createHash, randomBytes } from 'node:crypto';
import {
  ConflictException,
  Injectable,
  Logger,
  UnauthorizedException,
} from '@nestjs/common';
import { InjectDrizzle } from '@nestjs/drizzle';
import { JwtService } from '@nestjs/jwt';
import bcrypt from 'bcrypt';
import { and, eq, gt, isNotNull, isNull } from 'drizzle-orm';
import type { Database } from '../db/database.js';
import { refreshTokens, users } from '../db/schema.js';
import type { PublicUser } from '../users/entities/user.entity.js';
import { userColumns } from '../users/users.service.js';
import { LoginDto } from './dto/login.dto.js';
import { RegisterDto } from './dto/register.dto.js';
import type { AccessTokenPayload } from './jwt-auth.guard.js';

/** What POST /auth/refresh answers with. */
export interface TokenPair {
  accessToken: string;
  refreshToken: string;
}

/** What POST /auth/login and /auth/register answer with. */
export interface Session extends TokenPair {
  user: PublicUser;
}

/** bcrypt's cost. Each +1 doubles the time one hash (or one guess) takes. */
const BCRYPT_ROUNDS = 12;

const REFRESH_TOKEN_DAYS = 7;

/**
 * Refresh tokens are stored hashed, so a leaked database can't be used to log
 * in. A fast hash is enough: unlike passwords, they are too random to guess.
 */
const hashToken = (token: string) =>
  createHash('sha256').update(token).digest('hex');

@Injectable()
export class AuthService {
  private readonly logger = new Logger(AuthService.name);

  /** Compared against when the email is unknown; see login(). */
  private readonly dummyHash = bcrypt.hash(
    randomBytes(16).toString('hex'),
    BCRYPT_ROUNDS,
  );

  constructor(
    @InjectDrizzle() private readonly db: Database,
    private readonly jwt: JwtService,
  ) {}

  /** POST /auth/register. Creates an employee and logs them in. */
  async register({ name, email, password }: RegisterDto): Promise<Session> {
    const passwordHash = await bcrypt.hash(password, BCRYPT_ROUNDS);

    // The role is left out, so the column's default (EMPLOYEE) applies.
    const [user] = await this.db
      .insert(users)
      .values({ name, email, passwordHash })
      // No row comes back when the email exists, even if two people register at once.
      .onConflictDoNothing({ target: users.email })
      .returning(userColumns);

    if (!user) throw new ConflictException('This email is already registered');
    return this.createSession(user);
  }

  /** POST /auth/login. */
  async login({ email, password }: LoginDto): Promise<Session> {
    const [found] = await this.db
      .select({ ...userColumns, passwordHash: users.passwordHash })
      .from(users)
      .where(eq(users.email, email))
      .limit(1);

    // Always compare, and always give the same message, so neither the answer
    // nor its timing tells a stranger which emails have an account.
    const matches = await bcrypt.compare(
      password,
      found?.passwordHash ?? (await this.dummyHash),
    );
    if (!found || !matches) {
      throw new UnauthorizedException('Wrong email or password');
    }
    if (!found.isActive) {
      throw new UnauthorizedException('This account is deactivated');
    }

    const { passwordHash: _, ...user } = found;
    return this.createSession(user);
  }

  /**
   * POST /auth/refresh. Each refresh token works once: this revokes it and
   * answers with a new pair.
   */
  async refresh(refreshToken: string): Promise<TokenPair> {
    const tokenHash = hashToken(refreshToken);

    // Check and revoke in one statement, so of two parallel calls only one wins.
    const [used] = await this.db
      .update(refreshTokens)
      .set({ revokedAt: new Date() })
      .where(
        and(
          eq(refreshTokens.tokenHash, tokenHash),
          isNull(refreshTokens.revokedAt),
          gt(refreshTokens.expiresAt, new Date()),
        ),
      )
      .returning({ userId: refreshTokens.userId });

    if (!used) {
      await this.handleReuse(tokenHash);
      throw new UnauthorizedException('Invalid or expired refresh token');
    }
    return this.createTokens(await this.me(used.userId));
  }

  /** POST /auth/logout. The access token still works until it expires (15 min). */
  async logout(userId: string, refreshToken: string): Promise<void> {
    await this.db
      .update(refreshTokens)
      .set({ revokedAt: new Date() })
      .where(
        and(
          eq(refreshTokens.tokenHash, hashToken(refreshToken)),
          eq(refreshTokens.userId, userId),
          isNull(refreshTokens.revokedAt),
        ),
      );
  }

  /** GET /auth/me. 401 when the account was deactivated since the login. */
  async me(userId: string): Promise<PublicUser> {
    const [user] = await this.db
      .select(userColumns)
      .from(users)
      .where(and(eq(users.id, userId), eq(users.isActive, true)))
      .limit(1);

    if (!user) throw new UnauthorizedException('This account is deactivated');
    return user;
  }

  private async createSession(user: PublicUser): Promise<Session> {
    return { ...(await this.createTokens(user)), user };
  }

  private async createTokens(user: PublicUser): Promise<TokenPair> {
    const payload: AccessTokenPayload = { sub: user.id, role: user.role };
    const refreshToken = randomBytes(32).toString('base64url');

    await this.db.insert(refreshTokens).values({
      userId: user.id,
      tokenHash: hashToken(refreshToken),
      expiresAt: new Date(Date.now() + REFRESH_TOKEN_DAYS * 24 * 3600 * 1000),
    });
    return { accessToken: await this.jwt.signAsync(payload), refreshToken };
  }

  /**
   * A token that was already used came back, so it may have been stolen. We
   * can't tell the thief from the owner: log the user out on every device.
   */
  private async handleReuse(tokenHash: string): Promise<void> {
    const [reused] = await this.db
      .select({ userId: refreshTokens.userId })
      .from(refreshTokens)
      .where(
        and(
          eq(refreshTokens.tokenHash, tokenHash),
          isNotNull(refreshTokens.revokedAt),
        ),
      )
      .limit(1);
    if (!reused) return;

    this.logger.warn(
      `Refresh token reused, revoking all sessions: user=${reused.userId}`,
    );
    await this.db
      .update(refreshTokens)
      .set({ revokedAt: new Date() })
      .where(
        and(
          eq(refreshTokens.userId, reused.userId),
          isNull(refreshTokens.revokedAt),
        ),
      );
  }
}
