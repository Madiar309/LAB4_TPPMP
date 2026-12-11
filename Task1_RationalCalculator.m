// Лабораторна робота №4 (Лекція №6 «Властивості») — Завдання №1
// Раціональні числа: класи Rational та Calculator (Singleton). Objective-C, macOS Command Line Tool, ARC.
//
// Вимоги, що виконано:
//  • Calculator — Singleton (+sharedCalculator, dispatch_once; init/new недоступні).
//  • Rational та Calculator працюють лише через властивості (self.numerator, self.lastResult ...),
//    iVar-и напряму не використовуються.
//  • Самі операції виконує Rational (-add:, -subtract:, -multiply:, -divide:);
//    Calculator відповідає за виклик операцій та їх пріоритет.
//  • "+" і "-" — методи КЛАСУ Calculator, "*" і "/" — методи ЕКЗЕМПЛЯРА Calculator.
//  • Пріоритет операцій без дужок: спочатку * та :, потім + та - (зліва направо).
//  • Порівняння Rational (-compare:, -isEqual:) та копіювання (NSCopying).
//
// Збірка з терміналу: clang -fobjc-arc -framework Foundation Task1_RationalCalculator.m -o rational

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// ═════════════════════════ Rational ═════════════════════════

@interface Rational : NSObject <NSCopying>

@property (nonatomic, assign) NSInteger numerator;     // чисельник
@property (nonatomic, assign) NSInteger denominator;   // знаменник (завжди > 0 після нормалізації)
@property (nonatomic, readonly) double doubleValue;

- (instancetype)initWithNumerator:(NSInteger)numerator denominator:(NSInteger)denominator NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithInteger:(NSInteger)value;
+ (instancetype)rationalWithNumerator:(NSInteger)numerator denominator:(NSInteger)denominator;
/// Розбір рядка виду "3/4", "-5/6" або "7"
+ (nullable instancetype)rationalFromString:(NSString *)string;

- (instancetype)init NS_UNAVAILABLE;

// Арифметика — повертає НОВИЙ об'єкт
- (Rational *)add:(Rational *)other;
- (Rational *)subtract:(Rational *)other;
- (Rational *)multiply:(Rational *)other;
- (Rational *)divide:(Rational *)other;           // NSInvalidArgumentException при діленні на 0

// Порівняння
- (NSComparisonResult)compare:(Rational *)other;
- (BOOL)isEqualToRational:(Rational *)other;

@end

static NSInteger GCD(NSInteger a, NSInteger b) {
    a = labs(a); b = labs(b);
    while (b != 0) {
        NSInteger t = a % b;
        a = b;
        b = t;
    }
    return a == 0 ? 1 : a;
}

@implementation Rational

- (instancetype)initWithNumerator:(NSInteger)numerator denominator:(NSInteger)denominator {
    if (denominator == 0) {
        [NSException raise:NSInvalidArgumentException format:@"Знаменник не може дорівнювати нулю"];
    }
    self = [super init];
    if (self) {
        self.numerator = numerator;
        self.denominator = denominator;
        [self normalize];
    }
    return self;
}

- (instancetype)initWithInteger:(NSInteger)value {
    return [self initWithNumerator:value denominator:1];
}

+ (instancetype)rationalWithNumerator:(NSInteger)numerator denominator:(NSInteger)denominator {
    return [[self alloc] initWithNumerator:numerator denominator:denominator];
}

+ (nullable instancetype)rationalFromString:(NSString *)string {
    NSArray<NSString *> *parts = [string componentsSeparatedByString:@"/"];
    if (parts.count < 1 || parts.count > 2) return nil;

    NSInteger values[2] = {0, 1};
    for (NSUInteger i = 0; i < parts.count; i++) {
        NSScanner *scanner = [NSScanner scannerWithString:parts[i]];
        NSInteger value = 0;
        if (![scanner scanInteger:&value] || !scanner.isAtEnd) return nil;
        values[i] = value;
    }
    if (values[1] == 0) return nil;
    return [self rationalWithNumerator:values[0] denominator:values[1]];
}

/// Скорочення дробу та перенесення знаку в чисельник
- (void)normalize {
    NSInteger divisor = GCD(self.numerator, self.denominator);
    NSInteger sign = self.denominator < 0 ? -1 : 1;
    self.numerator = sign * self.numerator / divisor;
    self.denominator = sign * self.denominator / divisor;
}

- (double)doubleValue {
    return (double)self.numerator / (double)self.denominator;
}

#pragma mark Арифметика

- (Rational *)add:(Rational *)other {
    return [Rational rationalWithNumerator:self.numerator * other.denominator + other.numerator * self.denominator
                               denominator:self.denominator * other.denominator];
}

- (Rational *)subtract:(Rational *)other {
    return [Rational rationalWithNumerator:self.numerator * other.denominator - other.numerator * self.denominator
                               denominator:self.denominator * other.denominator];
}

- (Rational *)multiply:(Rational *)other {
    return [Rational rationalWithNumerator:self.numerator * other.numerator
                               denominator:self.denominator * other.denominator];
}

- (Rational *)divide:(Rational *)other {
    if (other.numerator == 0) {
        [NSException raise:NSInvalidArgumentException format:@"Ділення на нуль: %@ : %@", self, other];
    }
    return [Rational rationalWithNumerator:self.numerator * other.denominator
                               denominator:self.denominator * other.numerator];
}

#pragma mark Порівняння

- (NSComparisonResult)compare:(Rational *)other {
    // знаменники додатні, тому порівнюємо a*d та c*b
    NSInteger left = self.numerator * other.denominator;
    NSInteger right = other.numerator * self.denominator;
    if (left < right) return NSOrderedAscending;
    if (left > right) return NSOrderedDescending;
    return NSOrderedSame;
}

- (BOOL)isEqualToRational:(Rational *)other {
    return self.numerator == other.numerator && self.denominator == other.denominator;
}

- (BOOL)isEqual:(id)object {
    if (self == object) return YES;
    if (![object isKindOfClass:[Rational class]]) return NO;
    return [self isEqualToRational:(Rational *)object];
}

- (NSUInteger)hash {
    return (NSUInteger)self.numerator ^ ((NSUInteger)self.denominator << 16);
}

#pragma mark NSCopying

- (id)copyWithZone:(nullable NSZone *)zone {
    return [[[self class] allocWithZone:zone] initWithNumerator:self.numerator denominator:self.denominator];
}

- (NSString *)description {
    if (self.denominator == 1) {
        return [NSString stringWithFormat:@"%ld", (long)self.numerator];
    }
    return [NSString stringWithFormat:@"%ld/%ld", (long)self.numerator, (long)self.denominator];
}

@end

// ═════════════════════════ Calculator ═════════════════════════

@interface Calculator : NSObject

@property (nonatomic, strong, nullable) Rational *lastResult;      // результат останньої операції
@property (nonatomic, assign) NSUInteger operationsCount;          // скільки операцій виконано
@property (nonatomic, copy, nullable) NSString *lastExpression;    // останній обчислений вираз

+ (instancetype)sharedCalculator;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

// "+" та "-" — методи класу
+ (Rational *)add:(Rational *)left to:(Rational *)right;
+ (Rational *)subtract:(Rational *)right from:(Rational *)left;

// "*" та "/" — методи екземпляра
- (Rational *)multiply:(Rational *)left by:(Rational *)right;
- (Rational *)divide:(Rational *)left by:(Rational *)right;

// Порівняння
- (NSComparisonResult)compare:(Rational *)left with:(Rational *)right;

/// Обчислення ланцюжка операцій з урахуванням пріоритету (* та : раніше за + та -).
/// operators: @"+", @"-", @"*", @"/" (або @":", @"×", @"÷"). Кількість операндів = кількість операторів + 1.
- (Rational *)evaluateOperands:(NSArray<Rational *> *)operands operators:(NSArray<NSString *> *)operators;

/// Обчислення виразу з рядка, токени через пробіл. Ділення позначаємо ":" (щоб не плутати з дробом).
/// Приклад: @"1/2 + 3/4 * 2/3 - 1/6 : 1/3"
- (Rational *)evaluateExpression:(NSString *)expression;

@end

@interface Calculator ()
- (instancetype)initPrivate NS_DESIGNATED_INITIALIZER;
@end

@implementation Calculator

+ (instancetype)sharedCalculator {
    static Calculator *shared = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        shared = [[Calculator alloc] initPrivate];
    });
    return shared;
}

- (instancetype)initPrivate {
    self = [super init];
    if (self) {
        self.operationsCount = 0;
    }
    return self;
}

- (Rational *)storeResult:(Rational *)result {
    self.lastResult = result;
    self.operationsCount += 1;
    return result;
}

+ (Rational *)add:(Rational *)left to:(Rational *)right {
    return [[Calculator sharedCalculator] storeResult:[left add:right]];
}

+ (Rational *)subtract:(Rational *)right from:(Rational *)left {
    return [[Calculator sharedCalculator] storeResult:[left subtract:right]];
}

- (Rational *)multiply:(Rational *)left by:(Rational *)right {
    return [self storeResult:[left multiply:right]];
}

- (Rational *)divide:(Rational *)left by:(Rational *)right {
    return [self storeResult:[left divide:right]];
}

- (NSComparisonResult)compare:(Rational *)left with:(Rational *)right {
    return [left compare:right];
}

+ (BOOL)isHighPriority:(NSString *)op {
    return [@[@"*", @"×", @"/", @":", @"÷"] containsObject:op];
}

+ (BOOL)isKnownOperator:(NSString *)op {
    return [self isHighPriority:op] || [op isEqualToString:@"+"] || [op isEqualToString:@"-"];
}

- (Rational *)applyOperator:(NSString *)op left:(Rational *)left right:(Rational *)right {
    if ([op isEqualToString:@"+"]) return [Calculator add:left to:right];
    if ([op isEqualToString:@"-"]) return [Calculator subtract:right from:left];
    if ([op isEqualToString:@"*"] || [op isEqualToString:@"×"]) return [self multiply:left by:right];
    return [self divide:left by:right];
}

- (Rational *)evaluateOperands:(NSArray<Rational *> *)operands operators:(NSArray<NSString *> *)operators {
    if (operands.count == 0 || operands.count != operators.count + 1) {
        [NSException raise:NSInvalidArgumentException format:@"Некоректна кількість операндів/операторів"];
    }

    // Прохід 1: виконуємо * та : одразу, + та - відкладаємо
    NSMutableArray<Rational *> *terms = [NSMutableArray arrayWithObject:operands[0]];
    NSMutableArray<NSString *> *lowOperators = [NSMutableArray array];

    for (NSUInteger i = 0; i < operators.count; i++) {
        NSString *op = operators[i];
        Rational *next = operands[i + 1];
        if (![Calculator isKnownOperator:op]) {
            [NSException raise:NSInvalidArgumentException format:@"Невідомий оператор: %@", op];
        }
        if ([Calculator isHighPriority:op]) {
            Rational *last = terms.lastObject;
            terms[terms.count - 1] = [self applyOperator:op left:last right:next];
        } else {
            [lowOperators addObject:op];
            [terms addObject:next];
        }
    }

    // Прохід 2: + та - зліва направо
    Rational *result = terms[0];
    for (NSUInteger i = 0; i < lowOperators.count; i++) {
        result = [self applyOperator:lowOperators[i] left:result right:terms[i + 1]];
    }
    self.lastResult = result;
    return result;
}

- (Rational *)evaluateExpression:(NSString *)expression {
    NSArray<NSString *> *rawTokens = [expression componentsSeparatedByCharactersInSet:
                                      [NSCharacterSet whitespaceCharacterSet]];
    NSMutableArray<NSString *> *tokens = [NSMutableArray array];
    for (NSString *token in rawTokens) {
        if (token.length > 0) [tokens addObject:token];
    }

    NSMutableArray<Rational *> *operands = [NSMutableArray array];
    NSMutableArray<NSString *> *operators = [NSMutableArray array];
    for (NSUInteger i = 0; i < tokens.count; i++) {
        if (i % 2 == 0) {
            Rational *value = [Rational rationalFromString:tokens[i]];
            if (value == nil) {
                [NSException raise:NSInvalidArgumentException format:@"Некоректне число: %@", tokens[i]];
            }
            [operands addObject:value];
        } else {
            [operators addObject:tokens[i]];
        }
    }
    self.lastExpression = expression;
    return [self evaluateOperands:operands operators:operators];
}

@end

NS_ASSUME_NONNULL_END

// ═════════════════════════ Демонстрація ═════════════════════════

static NSString *ComparisonString(NSComparisonResult r) {
    switch (r) {
        case NSOrderedAscending:  return @"<";
        case NSOrderedDescending: return @">";
        default:                  return @"=";
    }
}

int main(int argc, const char * argv[]) {
    @autoreleasepool {
        Calculator *calc = [Calculator sharedCalculator];

        // Singleton
        NSLog(@"=== Singleton ===");
        NSLog(@"sharedCalculator == sharedCalculator: %@",
              calc == [Calculator sharedCalculator] ? @"YES" : @"NO");

        // Створення та нормалізація
        NSLog(@"=== Створення ===");
        Rational *a = [Rational rationalWithNumerator:1 denominator:2];
        Rational *b = [Rational rationalWithNumerator:3 denominator:4];
        Rational *c = [Rational rationalWithNumerator:6 denominator:-8];   // → -3/4
        Rational *d = [Rational rationalFromString:@"10/5"];               // → 2
        NSLog(@"a = %@, b = %@, c = %@ (з 6/-8), d = %@ (з 10/5)", a, b, c, d);

        // Основні операції
        NSLog(@"=== Операції ===");
        NSLog(@"%@ + %@ = %@   (метод класу)", a, b, [Calculator add:a to:b]);
        NSLog(@"%@ - %@ = %@   (метод класу)", a, b, [Calculator subtract:b from:a]);
        NSLog(@"%@ * %@ = %@   (метод екземпляра)", a, b, [calc multiply:a by:b]);
        NSLog(@"%@ : %@ = %@   (метод екземпляра)", a, b, [calc divide:a by:b]);
        NSLog(@"lastResult = %@, operationsCount = %lu", calc.lastResult, (unsigned long)calc.operationsCount);

        // Пріоритет операцій
        NSLog(@"=== Пріоритет ===");
        NSString *expr1 = @"1/2 + 3/4 * 2/3 - 1/6 : 1/3";    // 1/2 + 1/2 - 1/2 = 1/2
        NSLog(@"%@ = %@", expr1, [calc evaluateExpression:expr1]);
        NSString *expr2 = @"2 - 1/3 * 3 + 5/2 : 5";            // 2 - 1 + 1/2 = 3/2
        NSLog(@"%@ = %@", expr2, [calc evaluateExpression:expr2]);
        Rational *chain = [calc evaluateOperands:@[a, b, d, c] operators:@[@"+", @"*", @"-"]];
        NSLog(@"%@ + %@ * %@ - (%@) = %@", a, b, d, c, chain);          // 1/2 + 3/2 + 3/4 = 11/4

        // Порівняння
        NSLog(@"=== Порівняння ===");
        NSLog(@"%@ %@ %@", a, ComparisonString([calc compare:a with:b]), b);
        NSLog(@"%@ %@ %@", b, ComparisonString([calc compare:b with:c]), c);
        Rational *half = [Rational rationalWithNumerator:2 denominator:4];
        NSLog(@"%@ %@ %@, isEqual: %@", a, ComparisonString([a compare:half]), half,
              [a isEqual:half] ? @"YES" : @"NO");
        NSArray *sorted = [@[b, c, d, a] sortedArrayUsingSelector:@selector(compare:)];
        NSLog(@"Відсортовано: %@", [sorted componentsJoinedByString:@", "]);

        // Копіювання
        NSLog(@"=== Копіювання ===");
        Rational *copyOfA = [a copy];
        NSLog(@"copyOfA = %@, той самий об'єкт: %@, рівні: %@", copyOfA,
              copyOfA == a ? @"YES" : @"NO", [copyOfA isEqual:a] ? @"YES" : @"NO");
        copyOfA.numerator = 5;
        NSLog(@"Після зміни копії: a = %@, copyOfA = %@", a, copyOfA);

        // Обробка помилок
        NSLog(@"=== Ділення на нуль ===");
        @try {
            Rational *zero = [Rational rationalWithNumerator:0 denominator:7];
            [calc divide:a by:zero];
        } @catch (NSException *exception) {
            NSLog(@"Помилка: %@", exception.reason);
        }
    }
    return 0;
}
