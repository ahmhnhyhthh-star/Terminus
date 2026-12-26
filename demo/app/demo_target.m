#import "demo_target.h"

#import <sys/sysctl.h>

static NSString *SystemValue(const char *name)
{
    size_t size = 0;
    if (sysctlbyname(name, NULL, &size, NULL, 0) != 0 || size < 2) {
        return @"";
    }

    NSMutableData *data = [NSMutableData dataWithLength:size];
    if (sysctlbyname(name, data.mutableBytes, &size, NULL, 0) != 0) {
        return @"";
    }
    return [NSString stringWithUTF8String:data.bytes] ?: @"";
}

RCDemoTarget RCDemoCurrentTarget(NSString **machineOut, NSString **buildOut)
{
    NSString *machine = SystemValue("hw.machine");
    NSString *build = SystemValue("kern.osversion");
    if (machineOut) *machineOut = machine;
    if (buildOut) *buildOut = build;

    if ([machine isEqualToString:@"iPhone12,8"] &&
        [build isEqualToString:@"24B156"]) {
        return RCDemoTargetLegacy24B156;
    }
    if ([machine isEqualToString:@"iPhone19,4"] &&
        [build isEqualToString:@"24A94425"]) {
        return RCDemoTargetDuo24A94425;
    }
    if ([machine isEqualToString:@"iPhone19,2"] &&
        [build isEqualToString:@"24A446"]) {
        return RCDemoTargetX1Phone24A446;
    }
    if ([machine isEqualToString:@"iPad14,8"] &&
        [build isEqualToString:@"24A446"]) {
        return RCDemoTargetX1Pad24A446;
    }
    return RCDemoTargetUnsupported;
}

NSString *RCDemoTargetSummary(void)
{
    NSString *machine = nil;
    NSString *build = nil;
    RCDemoTarget target = RCDemoCurrentTarget(&machine, &build);
    NSString *name = @"unsupported";
    switch (target) {
        case RCDemoTargetLegacy24B156: name = @"legacy"; break;
        case RCDemoTargetDuo24A94425: name = @"duo"; break;
        case RCDemoTargetX1Phone24A446: name = @"x1-phone"; break;
        case RCDemoTargetX1Pad24A446: name = @"x1-pad"; break;
        default: break;
    }
    return [NSString stringWithFormat:@"%@ / %@ — %@",
        machine.length ? machine : @"?", build.length ? build : @"?", name];
}
