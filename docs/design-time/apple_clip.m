// Development only, never shipped. Compresses a made-up moving picture with the settings of docs/MACHOST.md, section 5, and says
// what Apple's encoder takes, refuses and gives. It looks at no screen and no camera, opens nothing and asks for no permission.
//   clang -O2 -fobjc-arc -Wall docs/design-time/apple_clip.m -o out/apple_clip -framework Foundation -framework VideoToolbox -framework CoreMedia -framework CoreVideo
//   out/apple_clip OUT.hevc WIDTH HEIGHT FRAMES BITS_PER_SECOND [OPTION...]
//     444           full colour: BGRA to 444v, profile Main 4:4:4
//     noltr         doesn't ask for long-term frames
//     normal        without the low-latency mode, to compare
//     repair=F:G    frame F is asked to build on what a viewer has who got everything up to frame G and nothing after it
//     key=F         frame F is asked to be a complete picture
//     ack=N         every frame names the long-term frames as arrived that are N or more frames old, each one once
//     every=K       with ack: only every K-th frame does so
//     all           with ack: names all of them each time, the oldest first
//     deep=N        up to N pictures in the encoder at once, 1 if it isn't said
//     rate=F:BITS   another bitrate from frame F on
//     still=F       the picture stands still from frame F on
//     fast          no waiting for the next 60th of a second
//     source=FILE   the first 3 pictures before they were compressed, blue, green, red, nothing
//     props         everything that the encoder says it knows
// Frames count from 1, as on the wire. mac/decode/clips/make.sh says how the clip in the tests was made.
#import <Foundation/Foundation.h>
#import <VideoToolbox/VideoToolbox.h>
#include <time.h>
#include <unistd.h>

static double now_ms(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW) / 1e6; }

static VTCompressionSessionRef session;
static NSMutableData *out;
static NSMutableDictionary<NSNumber *, NSNumber *> *tokens;  // frame -> token
static dispatch_semaphore_t came;
static double begun[100000], took[100000];
static int given, dropped;
static bool quiet;

static void came_out(void *ctx, void *frame_ref, OSStatus status, VTEncodeInfoFlags info, CMSampleBufferRef s) {
    int n = (int)(intptr_t)frame_ref;
    double ms = now_ms() - begun[n];
    if (status || !s || (info & kVTEncodeInfo_FrameDropped)) {
        printf("frame %d: NOTHING, status %d, dropped %d\n", n, (int)status, (info & kVTEncodeInfo_FrameDropped) != 0);
        dropped++;
        dispatch_semaphore_signal(came);
        return;
    }
    took[given++] = ms;
    NSArray *att = (__bridge NSArray *)CMSampleBufferGetSampleAttachmentsArray(s, false);
    NSDictionary *a = att.count ? att[0] : @{};
    bool complete = ![a[(id)kCMSampleAttachmentKey_NotSync] boolValue];
    id token = a[(id)kVTSampleAttachmentKey_RequireLTRAcknowledgementToken];
    if (!token) token = CFBridgingRelease(CMCopyDictionaryOfAttachments(NULL, s, kCMAttachmentMode_ShouldPropagate)) ?: nil, token = [token isKindOfClass:NSDictionary.class] ? token[(id)kVTSampleAttachmentKey_RequireLTRAcknowledgementToken] : nil;
    if (token) @synchronized (tokens) { tokens[@(n)] = token; }
    const uint8_t start[4] = {0, 0, 0, 1};
    CMFormatDescriptionRef f = CMSampleBufferGetFormatDescription(s);
    if (complete) {
        size_t count = 0;
        int len = 0;
        CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(f, 0, NULL, NULL, &count, &len);
        for (size_t i = 0; i < count; i++) {
            const uint8_t *p; size_t z;
            CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(f, i, &p, &z, NULL, NULL);
            [out appendBytes:start length:4];
            [out appendBytes:p length:z];
            if (n == 1) { printf("set %zu of %zu, %d-byte lengths:", i, count, len); for (size_t k = 0; k < z; k++) printf("%02x", p[k]); printf("\n"); }
        }
    }
    CMBlockBufferRef b = CMSampleBufferGetDataBuffer(s);
    size_t size = CMBlockBufferGetDataLength(b);
    NSMutableData *d = [NSMutableData dataWithLength:size];
    CMBlockBufferCopyDataBytes(b, 0, size, d.mutableBytes);
    const uint8_t *p = d.bytes;
    NSMutableString *kinds = [NSMutableString string];
    for (size_t at = 0; at + 4 < size;) {
        size_t z = ((size_t)p[at] << 24) | (p[at + 1] << 16) | (p[at + 2] << 8) | p[at + 3];
        if (z < 2 || at + 4 + z > size) { printf("frame %d: a length that doesn't fit\n", n); break; }
        [kinds appendFormat:@" %d/%zu", (p[at + 4] >> 1) & 63, z];
        if ((p[at + 5] & 7) != 1) [kinds appendFormat:@"(layer %d)", (p[at + 5] & 7) - 1];
        [out appendBytes:start length:4];
        [out appendBytes:p + at + 4 length:z];
        at += 4 + z;
    }
    if (!quiet || complete) printf("frame %d: %zu bytes, %.1f ms,%s units (kind/bytes)%s%s%s\n", n, size, ms, complete ? " complete," : "", kinds.UTF8String,
           token ? ", token " : "", token ? [token description].UTF8String : "");
    if (n == 1) for (id k in a) printf("  says %s = %s\n", [k description].UTF8String, [[a[k] description] stringByReplacingOccurrencesOfString:@"\n" withString:@" "].UTF8String);
    dispatch_semaphore_signal(came);
}

// A soft ground, a fine pattern, lines of red and blue, and boxes that move by 3 and 5 pixels a frame.
static void paint(CVPixelBufferRef b, int t) {
    CVPixelBufferLockBaseAddress(b, 0);
    size_t w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b), row = CVPixelBufferGetBytesPerRow(b);
    uint8_t *base = CVPixelBufferGetBaseAddress(b);
    for (size_t y = 0; y < h; y++) {
        uint32_t *p = (uint32_t *)(base + y * row);
        for (size_t x = 0; x < w; x++) {
            uint32_t r = 40 + 160 * x / w, g = 60 + 150 * y / h, bl = 200 - 120 * x / w;
            if (y > h / 2 && x < w / 4) { uint32_t on = ((x + t) / 2 + y / 3) % 5 == 0; r = g = bl = on ? 20 : 235; }
            if (y > h / 2 && x > w * 3 / 4) { uint32_t red = (x / 2) % 2; r = red ? 230 : 20; g = 20; bl = red ? 20 : 230; }
            p[x] = 0xff000000u | r << 16 | g << 8 | bl;
        }
    }
    const uint32_t colors[4] = {0xffe02020u, 0xff20c040u, 0xfff0f0f0u, 0xff101010u};
    for (int k = 0; k < 4; k++) {
        size_t bw = w / 8, bh = h / 6, x0 = (t * 3 * (k + 1) + k * w / 5) % (w - bw), y0 = (t * (k % 2 ? 5 : 2) + k * h / 7) % (h - bh);
        for (size_t y = y0; y < y0 + bh; y++) for (size_t x = x0; x < x0 + bw; x++) ((uint32_t *)(base + y * row))[x] = colors[k];
    }
    CVPixelBufferUnlockBaseAddress(b, 0);
}

static bool set(CFStringRef key, CFTypeRef value, const char *must) {
    OSStatus s = VTSessionSetProperty(session, key, value);
    CFTypeRef back = NULL;
    OSStatus g = VTSessionCopyProperty(session, key, NULL, &back);
    NSString *said = g ? [NSString stringWithFormat:@"can't be read, %d", (int)g] : back ? [(__bridge id)back description] : @"nothing";
    printf("%-9s %-42s = %-26s %s (%d), reads back: %s\n", must, [(__bridge NSString *)key UTF8String], [[(__bridge id)value description] UTF8String], s ? "REFUSED" : "taken", (int)s, said.UTF8String);
    if (back) CFRelease(back);
    return s == 0;
}
static void read_back(CFStringRef key) {
    CFTypeRef back = NULL;
    OSStatus g = VTSessionCopyProperty(session, key, NULL, &back);
    printf("says      %-42s : %s (%d)\n", [(__bridge NSString *)key UTF8String], back ? [[(__bridge id)back description] UTF8String] : "nothing", (int)g);
    if (back) CFRelease(back);
}
static CVPixelBufferRef buffer(int w, int h, OSType kind) {
    CVPixelBufferRef b = NULL;
    NSDictionary *at = @{(id)kCVPixelBufferIOSurfacePropertiesKey: @{}};
    CVReturn r = CVPixelBufferCreate(NULL, w, h, kind, (__bridge CFDictionaryRef)at, &b);
    if (r) { printf("no buffer: %d\n", r); exit(1); }
    return b;
}
static int by_size(const void *a, const void *b) { double d = *(double *)a - *(double *)b; return d < 0 ? -1 : d > 0; }

int main(int argc, char **argv) { @autoreleasepool {
    if (argc < 6) { printf("see the top of apple_clip.m\n"); return 2; }
    setvbuf(stdout, NULL, _IOLBF, 0);
    int w = atoi(argv[2]), h = atoi(argv[3]), frames = atoi(argv[4]), bits = atoi(argv[5]);
    bool full = false, ltr = true, low = true, fast = false, props = false;
    int ack = 0, still = 0, every = 1, deep = 1;
    bool all_tokens = false;
    const char *source = NULL;
    NSMutableDictionary<NSNumber *, NSNumber *> *repairs = [NSMutableDictionary new], *rates = [NSMutableDictionary new];
    NSMutableSet<NSNumber *> *keys = [NSMutableSet new];
    for (int i = 6; i < argc; i++) {
        const char *o = argv[i]; int a, b;
        if (!strcmp(o, "444")) full = true;
        else if (!strcmp(o, "noltr")) ltr = false;
        else if (!strcmp(o, "normal")) low = false;
        else if (!strcmp(o, "fast")) fast = true;
        else if (!strcmp(o, "props")) props = true;
        else if (!strcmp(o, "quiet")) quiet = true;
        else if (sscanf(o, "repair=%d:%d", &a, &b) == 2) repairs[@(a)] = @(b);
        else if (sscanf(o, "rate=%d:%d", &a, &b) == 2) rates[@(a)] = @(b);
        else if (sscanf(o, "key=%d", &a) == 1) [keys addObject:@(a)];
        else if (sscanf(o, "ack=%d", &a) == 1) ack = a;
        else if (sscanf(o, "still=%d", &a) == 1) still = a;
        else if (sscanf(o, "every=%d", &a) == 1 && a > 0) every = a;
        else if (sscanf(o, "deep=%d", &a) == 1 && a > 0 && a < 6) deep = a;
        else if (!strcmp(o, "all")) all_tokens = true;
        else if (!strncmp(o, "source=", 7)) source = o + 7;
        else { printf("unknown: %s\n", o); return 2; }
    }
    if (frames >= 100000) return 2;
    out = [NSMutableData new]; tokens = [NSMutableDictionary new]; came = dispatch_semaphore_create(0);
    for (int i = 0; i < deep; i++) dispatch_semaphore_signal(came);
    NSMutableSet<NSNumber *> *named = [NSMutableSet new];

    OSType kind = full ? kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange;
    NSMutableDictionary *spec = [@{(id)kVTVideoEncoderSpecification_RequireHardwareAcceleratedVideoEncoder: @YES} mutableCopy];
    if (low) spec[(id)kVTVideoEncoderSpecification_EnableLowLatencyRateControl] = @YES;
    NSDictionary *image = @{(id)kCVPixelBufferPixelFormatTypeKey: @(kind), (id)kCVPixelBufferIOSurfacePropertiesKey: @{}};
    double t0 = now_ms();
    OSStatus s = VTCompressionSessionCreate(NULL, w, h, kCMVideoCodecType_HEVC, (__bridge CFDictionaryRef)spec, (__bridge CFDictionaryRef)image, NULL, came_out, NULL, &session);
    printf("open %dx%d %s, %s, hardware required: %s (%d), %.0f ms\n", w, h, full ? "444v" : "420v", low ? "low latency" : "normal", s ? "REFUSED" : "taken", (int)s, now_ms() - t0);
    if (s) return 1;
    bool ok = set(kVTCompressionPropertyKey_RealTime, kCFBooleanTrue, "must");
    ok &= set(kVTCompressionPropertyKey_ProfileLevel, full ? CFSTR("HEVC_Main444_AutoLevel") : kVTProfileLevel_HEVC_Main_AutoLevel, "must");
    ok &= set(kVTCompressionPropertyKey_AllowFrameReordering, kCFBooleanFalse, "must");
    ok &= set(kVTCompressionPropertyKey_ExpectedFrameRate, (__bridge CFTypeRef)@60, "must");
    ok &= set(kVTCompressionPropertyKey_AverageBitRate, (__bridge CFTypeRef)@(bits), "must");
    ok &= set(kVTCompressionPropertyKey_ColorPrimaries, kCVImageBufferColorPrimaries_ITU_R_709_2, "must");
    ok &= set(kVTCompressionPropertyKey_TransferFunction, kCVImageBufferTransferFunction_sRGB, "must");
    ok &= set(kVTCompressionPropertyKey_YCbCrMatrix, kCVImageBufferYCbCrMatrix_ITU_R_709_2, "must");
    if (ltr) set(kVTCompressionPropertyKey_EnableLTR, kCFBooleanTrue, "tried");
    set(kVTCompressionPropertyKey_PrioritizeEncodingSpeedOverQuality, kCFBooleanTrue, "tried");
    set(kVTCompressionPropertyKey_MaxKeyFrameInterval, (__bridge CFTypeRef)@7200, "tried");
    set(kVTCompressionPropertyKey_AllowOpenGOP, kCFBooleanFalse, "tried");
    set(kVTCompressionPropertyKey_MaximumRealTimeFrameRate, (__bridge CFTypeRef)@60, "tried");
    printf("all that must be taken: %s\n", ok ? "yes" : "NO");
    s = VTCompressionSessionPrepareToEncodeFrames(session);
    printf("prepare: %d\n", (int)s);
    read_back(kVTCompressionPropertyKey_UsingHardwareAcceleratedVideoEncoder);
    read_back(kVTCompressionPropertyKey_EncoderID);
    read_back(kVTCompressionPropertyKey_ProfileLevel);
    read_back(kVTCompressionPropertyKey_EnableLTR);
    read_back(kVTCompressionPropertyKey_MaxFrameDelayCount);
    read_back(kVTCompressionPropertyKey_BaseLayerFrameRateFraction);
    read_back(kVTCompressionPropertyKey_MaxKeyFrameIntervalDuration);
    read_back(kVTCompressionPropertyKey_ReferenceBufferCount);
    read_back(kVTCompressionPropertyKey_SupportedPresetDictionaries);
    if (props) {
        CFDictionaryRef all = NULL;
        VTSessionCopySupportedPropertyDictionary(session, &all);
        for (NSString *k in [[(__bridge NSDictionary *)all allKeys] sortedArrayUsingSelector:@selector(compare:)]) printf("knows %s\n", k.UTF8String);
    }

    VTPixelTransferSessionRef turn = NULL;
    VTPixelTransferSessionCreate(NULL, &turn);
    VTSessionSetProperty(turn, kVTPixelTransferPropertyKey_DestinationColorPrimaries, kCVImageBufferColorPrimaries_ITU_R_709_2);
    VTSessionSetProperty(turn, kVTPixelTransferPropertyKey_DestinationTransferFunction, kCVImageBufferTransferFunction_sRGB);
    VTSessionSetProperty(turn, kVTPixelTransferPropertyKey_DestinationYCbCrMatrix, kCVImageBufferYCbCrMatrix_ITU_R_709_2);
    CVPixelBufferRef rgb = buffer(w, h, kCVPixelFormatType_32BGRA);
    CVBufferSetAttachment(rgb, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_709_2, kCVAttachmentMode_ShouldPropagate);
    CVBufferSetAttachment(rgb, kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_sRGB, kCVAttachmentMode_ShouldPropagate);
    FILE *src = source ? fopen(source, "wb") : NULL;
    // Six pictures in turn, as capture has them. One in the encoder at a time.
    CVPixelBufferRef ring[6];
    for (int i = 0; i < 6; i++) ring[i] = buffer(w, h, kind);
    double start = 0, from_ten = 0;
    for (int n = 1; n <= frames; n++) { @autoreleasepool {
        int t = still && n > still ? still : n;
        bool rest = still && n > still + 6;  // All six hold the same picture by then.
        if (!rest) paint(rgb, t);
        if (src && n <= 3) {
            CVPixelBufferLockBaseAddress(rgb, 1);
            for (int y = 0; y < h; y++) fwrite((char *)CVPixelBufferGetBaseAddress(rgb) + y * CVPixelBufferGetBytesPerRow(rgb), 4, w, src);
            CVPixelBufferUnlockBaseAddress(rgb, 1);
        }
        s = rest ? 0 : VTPixelTransferSessionTransferImage(turn, rgb, ring[n % 6]);
        if (s) { printf("turning colours: %d\n", (int)s); return 1; }
        if (rates[@(n)]) { printf("before frame %d: ", n); set(kVTCompressionPropertyKey_AverageBitRate, (__bridge CFTypeRef)rates[@(n)], "asked"); }
        NSMutableDictionary *o = [NSMutableDictionary new];
        int good = repairs[@(n)] ? repairs[@(n)].intValue : ack && n % every == 0 ? n - ack : 0;
        if (repairs[@(n)]) o[(id)kVTEncodeFrameOptionKey_ForceLTRRefresh] = @YES;
        if (good > 0) {
            NSMutableArray *have = [NSMutableArray new];
            @synchronized (tokens) { for (NSNumber *f in [tokens.allKeys sortedArrayUsingSelector:@selector(compare:)]) if (f.intValue <= good && (all_tokens || ![named containsObject:f])) { [have addObject:tokens[f]]; [named addObject:f]; } }
            if (have.count) o[(id)kVTEncodeFrameOptionKey_AcknowledgedLTRTokens] = have;
            if (repairs[@(n)]) printf("asked for frame %d: build on what arrived up to %d, tokens %s\n", n, good, [[have componentsJoinedByString:@" "] UTF8String]);
        }
        if ([keys containsObject:@(n)]) { o[(id)kVTEncodeFrameOptionKey_ForceKeyFrame] = @YES; printf("asked for frame %d: a complete picture\n", n); }
        if (n == 1) start = now_ms();
        if (n == 11) from_ten = now_ms() - start;
        while (!fast && now_ms() < start + (n - 1) * 1000.0 / 60) usleep(300);
        // The wait comes before the picture goes in, so a full encoder makes it later and not slower.
        if (dispatch_semaphore_wait(came, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC))) printf("before frame %d: nothing for 3 s\n", n);
        begun[n] = now_ms();
        s = VTCompressionSessionEncodeFrame(session, ring[n % 6], CMTimeMake(n, 60), kCMTimeInvalid, o.count ? (__bridge CFDictionaryRef)o : NULL, (void *)(intptr_t)n, NULL);
        if (s) { printf("frame %d: refused, %d\n", n, (int)s); dispatch_semaphore_signal(came); continue; }
        if (deep == 1) { dispatch_semaphore_wait(came, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC)); dispatch_semaphore_signal(came); }
    } }
    VTCompressionSessionCompleteFrames(session, kCMTimeInvalid);
    double all = now_ms() - start;
    if (src) fclose(src);
    if (given) {
        double first = took[0];
        qsort(took, given, sizeof *took, by_size);
        printf("%d frames came, %d didn't, %lu bytes, %.2f Mbit/s at 60 a second. In the encoder: first %.1f, median %.1f, p95 %.1f, worst %.1f ms. %.0f ms in all, %.0f ms of it after frame 10\n",
               given, dropped, (unsigned long)out.length, out.length * 8.0 * 60 / given / 1e6, first, took[given / 2], took[(given * 95 - 1) / 100], took[given - 1], all, all - from_ten);
    }
    read_back(kVTCompressionPropertyKey_UsingHardwareAcceleratedVideoEncoder);
    VTCompressionSessionInvalidate(session);
    return [out writeToFile:@(argv[1]) atomically:YES] ? 0 : 1;
} }
