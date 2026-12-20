// SayrPercussionSynth.hpp — 28-voice physical percussion & DrumLab synthesis renderer.
#pragma once

#include "SayrBodyAndFX.hpp"

namespace {

inline void renderDrumSample(DrumSynthVoice& d, double invSr, uint64_t& rng,
                             double dumGain, double takGain, double kaGain, double riqqGain,
                             double& percL, double& percR,
                             double membraneTension = 1.0, double strikePosition = 0.35) {
    const double t = d.age;
    const double savedPitch = d.pitchJitter;
    const double savedTone = d.toneJitter;
    const double tensionMult = std::clamp(membraneTension, 0.5, 1.8);
    const double strikeBright = 0.72 + std::clamp(strikePosition, 0.0, 1.0) * 0.78;
    d.pitchJitter = savedPitch * tensionMult;
    d.toneJitter = savedTone * strikeBright;
    switch (d.kind) {
        case SAYR_DRUM_DUM: {
            // Circular membrane Bessel modes (1.000, 1.594, 2.136, 2.296) + round-robin decay/tone variation
            const double pitch = (64.0 + 84.0 * std::exp(-t * 29.0)) * d.pitchJitter;
            d.phase += kTwoPi * pitch * invSr;
            d.phase2 += kTwoPi * (pitch * 1.594) * invSr;
            d.phase3 += kTwoPi * (pitch * 2.136) * invSr;
            d.phase4 += kTwoPi * (pitch * 2.296) * invSr;
            const double m0 = std::sin(d.phase) * std::exp(-t * 6.8 * d.decayJitter);
            const double m1 = 0.26 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 16.5 * d.decayJitter);
            const double m2 = 0.14 * d.toneJitter * std::sin(d.phase3) * std::exp(-t * 28.0 * d.decayJitter);
            const double m3 = 0.09 * d.toneJitter * std::sin(d.phase4) * std::exp(-t * 36.0 * d.decayJitter);
            const double s = (m0 + m1 + m2 + m3) * 0.54 * d.vel * dumGain;
            percL += s;
            percR += s;
            if (t > 0.48) d.active = false;
            break;
        }
        case SAYR_DRUM_TAK: {
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            const double fRim = 455.0 * d.pitchJitter;
            d.phase += kTwoPi * fRim * invSr;
            d.phase2 += kTwoPi * (fRim * 1.594) * invSr;
            d.phase3 += kTwoPi * (fRim * 2.296) * invSr;
            const double modal = 0.42 * std::sin(d.phase) + 0.24 * d.toneJitter * std::sin(d.phase2) + 0.16 * d.toneJitter * std::sin(d.phase3);
            const double s = (modal + 0.36 * d.toneJitter * noise * std::exp(-t * 58.0 * d.decayJitter)) * std::exp(-t * 34.0 * d.decayJitter) * 0.38 * d.vel * takGain;
            percL += s * 0.86;
            percR += s * 1.12;
            if (t > 0.17) d.active = false;
            break;
        }
        case SAYR_DRUM_KA: {
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            const double fKa = 675.0 * d.pitchJitter;
            d.phase += kTwoPi * fKa * invSr;
            d.phase2 += kTwoPi * (fKa * 1.594) * invSr;
            d.phase3 += kTwoPi * (fKa * 2.136) * invSr;
            const double modal = 0.34 * std::sin(d.phase) + 0.20 * d.toneJitter * std::sin(d.phase2) + 0.14 * d.toneJitter * std::sin(d.phase3);
            const double s = (modal + 0.48 * d.toneJitter * noise) * std::exp(-t * 50.0 * d.decayJitter) * 0.25 * d.vel * kaGain;
            percL += s * 1.14;
            percR += s * 0.84;
            if (t > 0.11) d.active = false;
            break;
        }
        case SAYR_DRUM_RIQQ: {
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            const double fJingle = 5180.0 * d.pitchJitter;
            d.phase += kTwoPi * fJingle * invSr;
            d.phase2 += kTwoPi * (fJingle * 1.31) * invSr;
            d.phase3 += kTwoPi * (fJingle * 1.73) * invSr;
            const double shimmer = 0.32 * std::sin(d.phase)
                + 0.26 * d.toneJitter * std::sin(d.phase2)
                + 0.22 * d.toneJitter * std::sin(d.phase3)
                + 0.44 * d.toneJitter * noise;
            const double s = shimmer * std::exp(-t * 36.0 * d.decayJitter) * 0.22 * d.vel * riqqGain;
            percL += s * 0.78;
            percR += s * 1.20;
            if (t > 0.16) d.active = false;
            break;
        }
        case SAYR_DRUM_BENDIR: {
            // North African frame drum with buzzing gut snares stretched under the head
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            const double pitch = (92.0 + 36.0 * std::exp(-t * 20.0)) * d.pitchJitter;
            d.phase += kTwoPi * pitch * invSr;
            d.phase2 += kTwoPi * (pitch * 1.594) * invSr;
            d.phase3 += kTwoPi * (pitch * 3.12) * invSr;
            const double head = std::sin(d.phase) * std::exp(-t * 6.0 * d.decayJitter) + 0.28 * std::sin(d.phase2) * std::exp(-t * 14.0 * d.decayJitter);
            const double snareBuzz = (0.34 * noise + 0.18 * std::sin(d.phase3)) * d.toneJitter * std::exp(-t * 11.5 * d.decayJitter) * (0.55 + 0.45 * std::abs(std::sin(d.phase)));
            const double s = (head + snareBuzz) * 0.48 * d.vel * dumGain;
            percL += s * 0.96;
            percR += s * 1.04;
            if (t > 0.42) d.active = false;
            break;
        }
        case SAYR_DRUM_DARBUKA_SLAP: {
            // Crisp high-tension rim slap / pop
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            const double fSlap = 1180.0 * d.pitchJitter;
            d.phase += kTwoPi * fSlap * invSr;
            d.phase2 += kTwoPi * (fSlap * 1.62) * invSr;
            const double snap = (0.52 * d.toneJitter * noise * std::exp(-t * 72.0 * d.decayJitter) + 0.36 * std::sin(d.phase) + 0.22 * d.toneJitter * std::sin(d.phase2)) * std::exp(-t * 42.0 * d.decayJitter);
            const double s = snap * 0.44 * d.vel * takGain;
            percL += s * 1.08;
            percR += s * 0.92;
            if (t > 0.12) d.active = false;
            break;
        }
        case SAYR_DRUM_DAF: {
            // Persian deep frame drum with cascading interior metal rings
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            const double pitch = (74.0 + 48.0 * std::exp(-t * 18.0)) * d.pitchJitter;
            d.phase += kTwoPi * pitch * invSr;
            d.phase2 += kTwoPi * (pitch * 1.594) * invSr;
            d.phase3 += kTwoPi * (3650.0 * d.pitchJitter) * invSr;
            d.phase4 += kTwoPi * (4920.0 * d.pitchJitter) * invSr;
            const double body = (std::sin(d.phase) * std::exp(-t * 5.2 * d.decayJitter) + 0.24 * std::sin(d.phase2) * std::exp(-t * 12.0 * d.decayJitter));
            const double rings = (0.28 * std::sin(d.phase3) + 0.22 * std::sin(d.phase4) + 0.36 * noise) * d.toneJitter * std::exp(-t * 13.0 * d.decayJitter) * (1.0 - std::exp(-t * 65.0));
            const double s = (body * 0.56 + rings * 0.36) * d.vel * dumGain;
            percL += s * 0.90;
            percR += s * 1.10;
            if (t > 0.50) d.active = false;
            break;
        }
        case SAYR_DRUM_DRUMLAB_KICK: {
            // DrumLab Kick: sub-sine pitch drop (148 Hz -> 45 Hz) + crisp beater click
            const double fKick = (45.0 + 103.0 * std::exp(-t * 36.0)) * d.pitchJitter;
            d.phase += kTwoPi * fKick * invSr;
            const double click = std::sin(t * kTwoPi * 1650.0) * std::exp(-t * 240.0 * d.decayJitter) * 0.28 * d.toneJitter;
            const double sub = std::sin(d.phase) * std::exp(-t * 6.8 * d.decayJitter);
            const double s = std::tanh((sub * 0.88 + click) * 1.25) * 0.68 * d.vel * dumGain;
            percL += s;
            percR += s;
            if (t > 0.42) d.active = false;
            break;
        }
        case SAYR_DRUM_DRUMLAB_SNARE: {
            // DrumLab Snare: 192 Hz shell resonance + tight snare-wire filtered noise
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            const double fShell = (192.0 + 62.0 * std::exp(-t * 48.0)) * d.pitchJitter;
            d.phase += kTwoPi * fShell * invSr;
            d.phase2 += kTwoPi * (fShell * 1.73) * invSr;
            const double body = (0.58 * std::sin(d.phase) + 0.22 * d.toneJitter * std::sin(d.phase2)) * std::exp(-t * 22.0 * d.decayJitter);
            const double wires = noise * d.toneJitter * std::exp(-t * 17.5 * d.decayJitter) * 0.62;
            const double s = (body + wires) * 0.52 * d.vel * takGain;
            percL += s * 0.96;
            percR += s * 1.04;
            if (t > 0.26) d.active = false;
            break;
        }
        case SAYR_DRUM_DRUMLAB_HAT: {
            // DrumLab Closed Hi-Hat: 4-oscillator metallic cluster + crispy high-frequency noise
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            d.phase += kTwoPi * (4180.0 * d.pitchJitter) * invSr;
            d.phase2 += kTwoPi * (5630.0 * d.pitchJitter) * invSr;
            d.phase3 += kTwoPi * (7390.0 * d.pitchJitter) * invSr;
            d.phase4 += kTwoPi * (9410.0 * d.pitchJitter) * invSr;
            const double metal = 0.25 * (std::sin(d.phase) + std::sin(d.phase2) + std::sin(d.phase3) + std::sin(d.phase4));
            const double s = (metal * 0.55 * d.toneJitter + noise * 0.45) * std::exp(-t * 44.0 * d.decayJitter) * 0.34 * d.vel * riqqGain;
            percL += s * 1.08;
            percR += s * 0.92;
            if (t > 0.11) d.active = false;
            break;
        }
        case SAYR_DRUM_OPEN_HAT: {
            // Open Hi-Hat: extended metallic shimmer + sizzling air decay
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            d.phase += kTwoPi * (3920.0 * d.pitchJitter) * invSr;
            d.phase2 += kTwoPi * (5410.0 * d.pitchJitter) * invSr;
            d.phase3 += kTwoPi * (7120.0 * d.pitchJitter) * invSr;
            d.phase4 += kTwoPi * (9180.0 * d.pitchJitter) * invSr;
            const double metal = 0.25 * (std::sin(d.phase) + std::sin(d.phase2) + std::sin(d.phase3) + std::sin(d.phase4));
            const double s = (metal * 0.52 * d.toneJitter + noise * 0.48) * std::exp(-t * 7.8 * d.decayJitter) * 0.36 * d.vel * riqqGain;
            percL += s * 1.12;
            percR += s * 0.88;
            if (t > 0.52) d.active = false;
            break;
        }
        case SAYR_DRUM_RIDE: {
            // Ride Cymbal: crystalline bronze ping + long shimmering bow sustain
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            d.phase += kTwoPi * (2840.0 * d.pitchJitter) * invSr;
            d.phase2 += kTwoPi * (4370.0 * d.pitchJitter) * invSr;
            d.phase3 += kTwoPi * (6190.0 * d.pitchJitter) * invSr;
            d.phase4 += kTwoPi * (8420.0 * d.pitchJitter) * invSr;
            const double ping = (0.45 * std::sin(d.phase) + 0.35 * std::sin(d.phase2)) * std::exp(-t * 16.0 * d.decayJitter);
            const double wash = (0.28 * std::sin(d.phase3) + 0.24 * std::sin(d.phase4) + 0.32 * noise) * std::exp(-t * 3.4 * d.decayJitter);
            const double s = (ping * 0.62 + wash * 0.42 * d.toneJitter) * 0.36 * d.vel * riqqGain;
            percL += s * 0.82;
            percR += s * 1.18;
            if (t > 0.95) d.active = false;
            break;
        }
        case SAYR_DRUM_CRASH: {
            // Crash Cymbal: wide broadband bronze impact + lush stereo wash
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            d.phase += kTwoPi * (2140.0 * d.pitchJitter) * invSr;
            d.phase2 += kTwoPi * (3580.0 * d.pitchJitter) * invSr;
            d.phase3 += kTwoPi * (5490.0 * d.pitchJitter) * invSr;
            d.phase4 += kTwoPi * (7880.0 * d.pitchJitter) * invSr;
            const double cluster = 0.25 * (std::sin(d.phase) + std::sin(d.phase2) + std::sin(d.phase3) + std::sin(d.phase4));
            const double env = (1.0 - std::exp(-t * 180.0)) * std::exp(-t * 2.6 * d.decayJitter);
            const double s = (cluster * 0.46 + noise * 0.54 * d.toneJitter) * env * 0.42 * d.vel * riqqGain;
            percL += s * 1.15;
            percR += s * 0.85;
            if (t > 1.25) d.active = false;
            break;
        }
        case SAYR_DRUM_TOM_LOW: {
            // Floor Tom: 84Hz resonant membrane with warm downward pitch envelope
            const double fTom = (84.0 + 48.0 * std::exp(-t * 24.0)) * d.pitchJitter;
            d.phase += kTwoPi * fTom * invSr;
            d.phase2 += kTwoPi * (fTom * 1.594) * invSr;
            const double s = (std::sin(d.phase) * std::exp(-t * 5.8 * d.decayJitter) + 0.24 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 15.0 * d.decayJitter)) * 0.56 * d.vel * dumGain;
            percL += s * 0.86;
            percR += s * 1.14;
            if (t > 0.52) d.active = false;
            break;
        }
        case SAYR_DRUM_TOM_MID: {
            // Rack Tom Mid: 126Hz punchy shell
            const double fTom = (126.0 + 58.0 * std::exp(-t * 28.0)) * d.pitchJitter;
            d.phase += kTwoPi * fTom * invSr;
            d.phase2 += kTwoPi * (fTom * 1.594) * invSr;
            const double s = (std::sin(d.phase) * std::exp(-t * 7.6 * d.decayJitter) + 0.26 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 19.0 * d.decayJitter)) * 0.52 * d.vel * dumGain;
            percL += s * 0.94;
            percR += s * 1.06;
            if (t > 0.42) d.active = false;
            break;
        }
        case SAYR_DRUM_TOM_HIGH: {
            // Rack Tom High: 176Hz bright melodic tom
            const double fTom = (176.0 + 72.0 * std::exp(-t * 32.0)) * d.pitchJitter;
            d.phase += kTwoPi * fTom * invSr;
            d.phase2 += kTwoPi * (fTom * 1.594) * invSr;
            const double s = (std::sin(d.phase) * std::exp(-t * 9.5 * d.decayJitter) + 0.28 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 23.0 * d.decayJitter)) * 0.48 * d.vel * takGain;
            percL += s * 1.12;
            percR += s * 0.88;
            if (t > 0.34) d.active = false;
            break;
        }
        case SAYR_DRUM_RIMSHOT: {
            // Cross-Stick / Rimshot: woody 460Hz + 1680Hz sharp rim crack
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            d.phase += kTwoPi * (460.0 * d.pitchJitter) * invSr;
            d.phase2 += kTwoPi * (1680.0 * d.pitchJitter) * invSr;
            d.phase3 += kTwoPi * (2940.0 * d.pitchJitter) * invSr;
            const double crack = (0.48 * std::sin(d.phase) + 0.34 * std::sin(d.phase2) + 0.22 * std::sin(d.phase3) + 0.35 * noise) * std::exp(-t * 52.0 * d.decayJitter);
            const double s = crack * 0.46 * d.vel * takGain;
            percL += s * 0.90;
            percR += s * 1.10;
            if (t > 0.11) d.active = false;
            break;
        }
        case SAYR_DRUM_CLAP: {
            // Hand Clap / Palmas: 4-tap micro-flam burst + warm midrange room tail
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            double burst = 0.0;
            if (t < 0.009) burst = std::exp(-t * 160.0);
            else if (t < 0.019) burst = std::exp(-(t - 0.009) * 150.0) * 0.88;
            else if (t < 0.030) burst = std::exp(-(t - 0.019) * 140.0) * 0.82;
            else burst = std::exp(-(t - 0.030) * 20.0 * d.decayJitter) * 0.72;
            d.phase += kTwoPi * (1120.0 * d.pitchJitter) * invSr;
            const double body = noise * 0.76 + 0.24 * std::sin(d.phase) * noise;
            const double s = body * burst * 0.54 * d.vel * takGain;
            percL += s * 1.06;
            percR += s * 0.94;
            if (t > 0.26) d.active = false;
            break;
        }
        case SAYR_DRUM_CAJON_BASS: {
            // Flamenco / Peruvian Cajon Bass: warm 76Hz wooden box thump + front-plate knock
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            const double fBox = (76.0 + 52.0 * std::exp(-t * 34.0)) * d.pitchJitter;
            d.phase += kTwoPi * fBox * invSr;
            d.phase2 += kTwoPi * (235.0 * d.pitchJitter) * invSr;
            const double low = std::sin(d.phase) * std::exp(-t * 9.8 * d.decayJitter);
            const double knock = (0.30 * std::sin(d.phase2) + 0.22 * noise) * std::exp(-t * 48.0 * d.decayJitter);
            const double s = (low * 0.85 + knock) * 0.60 * d.vel * dumGain;
            percL += s * 0.98;
            percR += s * 1.02;
            if (t > 0.34) d.active = false;
            break;
        }
        case SAYR_DRUM_CAJON_SNARE: {
            // Cajon Snare Slap: crisp plywood corner slap + buzzing internal snare strings
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            d.phase += kTwoPi * (310.0 * d.pitchJitter) * invSr;
            d.phase2 += kTwoPi * (1420.0 * d.pitchJitter) * invSr;
            const double wood = (0.42 * std::sin(d.phase) + 0.24 * std::sin(d.phase2)) * std::exp(-t * 36.0 * d.decayJitter);
            const double wires = noise * d.toneJitter * std::exp(-t * 24.0 * d.decayJitter) * 0.56;
            const double s = (wood + wires) * 0.50 * d.vel * takGain;
            percL += s * 1.05;
            percR += s * 0.95;
            if (t > 0.22) d.active = false;
            break;
        }
        case SAYR_DRUM_CONGA_OPEN: {
            // Open Conga / Atabaque: resonant hand-tuned drum 196Hz with harmonic overtone
            const double fConga = (196.0 + 42.0 * std::exp(-t * 26.0)) * d.pitchJitter;
            d.phase += kTwoPi * fConga * invSr;
            d.phase2 += kTwoPi * (fConga * 1.56) * invSr;
            const double tone = std::sin(d.phase) * std::exp(-t * 8.4 * d.decayJitter) + 0.26 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 22.0 * d.decayJitter);
            const double s = tone * 0.52 * d.vel * dumGain;
            percL += s * 0.88;
            percR += s * 1.12;
            if (t > 0.36) d.active = false;
            break;
        }
        case SAYR_DRUM_CONGA_SLAP: {
            // Conga Slap / Quinto: dry high-tension palm pop
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            d.phase += kTwoPi * (780.0 * d.pitchJitter) * invSr;
            d.phase2 += kTwoPi * (1520.0 * d.pitchJitter) * invSr;
            const double pop = (0.44 * std::sin(d.phase) + 0.26 * std::sin(d.phase2) + 0.42 * noise * std::exp(-t * 68.0)) * std::exp(-t * 44.0 * d.decayJitter);
            const double s = pop * 0.48 * d.vel * takGain;
            percL += s * 1.10;
            percR += s * 0.90;
            if (t > 0.14) d.active = false;
            break;
        }
        case SAYR_DRUM_AGOGO_BELL: {
            // Agogo / Gongue / Cowbell: bright dual-mode struck iron bell
            const double fBell = 880.0 * d.pitchJitter;
            d.phase += kTwoPi * fBell * invSr;
            d.phase2 += kTwoPi * (fBell * 1.504) * invSr;
            d.phase3 += kTwoPi * (fBell * 2.756) * invSr;
            const double bell = 0.52 * std::sin(d.phase) * std::exp(-t * 11.5 * d.decayJitter)
                + 0.36 * std::sin(d.phase2) * std::exp(-t * 16.0 * d.decayJitter)
                + 0.18 * d.toneJitter * std::sin(d.phase3) * std::exp(-t * 28.0 * d.decayJitter);
            const double s = bell * 0.42 * d.vel * kaGain;
            percL += s * 0.80;
            percR += s * 1.20;
            if (t > 0.34) d.active = false;
            break;
        }
        case SAYR_DRUM_SHAKER_CAXIXI: {
            // Shaker / Caxixi: rhythmic granular basket bead envelope
            rng = rng * 6364136223846793005ULL + 1442695040888963407ULL;
            const double noise = static_cast<double>(static_cast<int64_t>(rng) >> 33) / static_cast<double>(1 << 30);
            d.phase += kTwoPi * (5850.0 * d.pitchJitter) * invSr;
            const double swell = std::sin(std::min(1.0, t / 0.045) * 3.14159265358979323846) * std::exp(-t * 22.0 * d.decayJitter);
            const double beads = (0.65 * noise + 0.35 * std::sin(d.phase) * noise) * swell;
            const double s = beads * 0.38 * d.vel * riqqGain;
            percL += s * 1.14;
            percR += s * 0.86;
            if (t > 0.16) d.active = false;
            break;
        }
        case SAYR_DRUM_SURDO_ZABUMBA: {
            // Brazilian Surdo / Zabumba: deep 56Hz felt-mallet resonance
            const double fSurdo = (56.0 + 34.0 * std::exp(-t * 18.0)) * d.pitchJitter;
            d.phase += kTwoPi * fSurdo * invSr;
            d.phase2 += kTwoPi * (fSurdo * 1.594) * invSr;
            const double bloom = 1.0 - std::exp(-t * 140.0);
            const double skin = (std::sin(d.phase) * std::exp(-t * 4.4 * d.decayJitter) + 0.22 * std::sin(d.phase2) * std::exp(-t * 12.0 * d.decayJitter)) * bloom;
            const double s = std::tanh(skin * 1.20) * 0.64 * d.vel * dumGain;
            percL += s;
            percR += s;
            if (t > 0.68) d.active = false;
            break;
        }
        case SAYR_DRUM_TABLA_DAYAN: {
            // Hindustani Tabla Dayan (Na/Tin): harmonic syahi-loaded circular membrane (1:2:3 harmonic modes)
            const double fTabla = (312.0 + 18.0 * std::exp(-t * 22.0)) * d.pitchJitter;
            d.phase += kTwoPi * fTabla * invSr;
            d.phase2 += kTwoPi * (fTabla * 2.0) * invSr;
            d.phase3 += kTwoPi * (fTabla * 3.01) * invSr;
            const double ring = 0.56 * std::sin(d.phase) * std::exp(-t * 7.2 * d.decayJitter)
                + 0.32 * d.toneJitter * std::sin(d.phase2) * std::exp(-t * 10.5 * d.decayJitter)
                + 0.16 * d.toneJitter * std::sin(d.phase3) * std::exp(-t * 18.0 * d.decayJitter);
            const double s = ring * 0.46 * d.vel * takGain;
            percL += s * 0.92;
            percR += s * 1.08;
            if (t > 0.46) d.active = false;
            break;
        }
        case SAYR_DRUM_808_SUB: {
            // 808 Sub Kick: long pitched 42Hz sine tail + crisp transient punch
            const double f808 = (42.0 + 118.0 * std::exp(-t * 42.0)) * d.pitchJitter;
            d.phase += kTwoPi * f808 * invSr;
            const double sub = std::sin(d.phase) * std::exp(-t * 3.2 * d.decayJitter);
            const double punch = std::sin(t * kTwoPi * 1200.0) * std::exp(-t * 280.0) * 0.18;
            const double s = std::tanh((sub * 0.94 + punch) * 1.35) * 0.70 * d.vel * dumGain;
            percL += s;
            percR += s;
            if (t > 0.85) d.active = false;
            break;
        }
        case SAYR_DRUM_CLAVE_WOOD: {
            // Rosewood Clave / Woodblock: resonant 2420Hz + 3810Hz woody strike
            const double fClave = 2420.0 * d.pitchJitter;
            d.phase += kTwoPi * fClave * invSr;
            d.phase2 += kTwoPi * (fClave * 1.574) * invSr;
            const double wood = (0.70 * std::sin(d.phase) + 0.30 * d.toneJitter * std::sin(d.phase2)) * std::exp(-t * 48.0 * d.decayJitter);
            const double s = wood * 0.42 * d.vel * kaGain;
            percL += s * 1.12;
            percR += s * 0.88;
            if (t > 0.10) d.active = false;
            break;
        }
        default:
            d.active = false;
            break;
    }
    d.pitchJitter = savedPitch;
    d.toneJitter = savedTone;
    d.age += invSr;
}

} // namespace
