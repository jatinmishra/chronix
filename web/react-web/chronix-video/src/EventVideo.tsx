import {
  AbsoluteFill,
  interpolate,
  Sequence,
  useCurrentFrame,
  useVideoConfig,
  spring,
  Easing,
} from 'remotion';
import React from 'react';
import { z } from 'zod';
import { zColor } from '@remotion/zod-types';
import { loadFont } from '@remotion/google-fonts/Inter';

// Load Inter font for better readability and modern look
const { fontFamily } = loadFont('normal', {
  weights: ['300', '400', '500', '600', '700', '800'],
});

export const eventVideoSchema = z.object({
  name: z.string(),
  startDateTime: z.string(),
  notes: z.string().optional(),
  guests: z.array(z.object({ id: z.string(), name: z.string() })).optional(),
  primaryColor: zColor(),
});

// --- Enhanced Animated Components ---

const AnimatedBackground: React.FC<{ primaryColor: string }> = ({ primaryColor }) => {
  const frame = useCurrentFrame();
  
  // Gradient animation
  const gradientRotation = interpolate(frame, [0, 300], [0, 360]);
  
  // Floating particles animation
  const particle1Y = interpolate(frame, [0, 300], [0, -100], { 
    extrapolateRight: 'clamp',
    easing: Easing.inOut(Easing.ease) 
  });
  const particle2Y = interpolate(frame, [0, 300], [0, -80], { 
    extrapolateRight: 'clamp',
    easing: Easing.inOut(Easing.ease) 
  });
  
  return (
    <AbsoluteFill>
      {/* Animated gradient background */}
      <div
        style={{
          position: 'absolute',
          top: 0,
          left: 0,
          right: 0,
          bottom: 0,
          background: `linear-gradient(${gradientRotation}deg, 
            ${primaryColor}15 0%, 
            ${primaryColor}08 35%, 
            transparent 70%
          )`,
        }}
      />
      
      {/* Floating geometric shapes */}
      <div
        style={{
          position: 'absolute',
          top: '20%',
          left: '10%',
          width: '150px',
          height: '150px',
          borderRadius: '30px',
          background: `${primaryColor}12`,
          transform: `translateY(${particle1Y}px) rotate(${gradientRotation * 0.5}deg)`,
          filter: 'blur(1px)',
        }}
      />
      <div
        style={{
          position: 'absolute',
          bottom: '15%',
          right: '8%',
          width: '120px',
          height: '120px',
          borderRadius: '50%',
          background: `${primaryColor}10`,
          transform: `translateY(${particle2Y}px) rotate(${-gradientRotation * 0.3}deg)`,
          filter: 'blur(1px)',
        }}
      />
    </AbsoluteFill>
  );
};

const ModernTitle: React.FC<{ title: string; primaryColor: string }> = ({ title, primaryColor }) => {
  const frame = useCurrentFrame();
  
  // Staggered letter animation
  const containerOpacity = interpolate(frame, [0, 20], [0, 1]);
  const scale = spring({ 
    frame, 
    fps: 30, 
    from: 0.8, 
    to: 1, 
    durationInFrames: 40,
    config: { damping: 12 }
  });
  
  // Split title into words for better animation
  const words = title.split(' ');
  
  // Calculate when the last word finishes appearing
  const lastWordIndex = words.length - 1;
  const lastWordStartFrame = lastWordIndex * 8;
  const lastWordEndFrame = lastWordStartFrame + 15;
  
  // Start underline animation only after all words are visible
  const underlineStartFrame = lastWordEndFrame + 10; // Small delay after last word
  const underlineEndFrame = underlineStartFrame + 30; // Slower animation
  
  // Calculate approximate title width based on character count
  const titleText = words.join(' ');
  const approximateWidth = Math.min(titleText.length * 45, 800); // Max width of 800px
  
  const underlineWidth = interpolate(
    frame, 
    [underlineStartFrame, underlineEndFrame], 
    [0, approximateWidth], 
    {
      extrapolateRight: 'clamp',
      easing: Easing.out(Easing.ease)
    }
  );
  
  // Underline opacity - only show after title is complete
  const underlineOpacity = interpolate(
    frame, 
    [underlineStartFrame - 5, underlineStartFrame], 
    [0, 1], 
    { extrapolateRight: 'clamp' }
  );
  
  return (
    <div
      style={{
        position: 'absolute',
        top: '15%',
        left: '50%',
        transform: `translateX(-50%) scale(${scale})`,
        opacity: containerOpacity,
        textAlign: 'center',
        width: '90%',
        maxWidth: '1000px',
      }}
    >
      <div 
        style={{ 
          marginBottom: '10px',
          display: 'flex',
          flexWrap: 'wrap',
          justifyContent: 'center',
          alignItems: 'center',
          gap: '20px',
        }}
      >
        {words.map((word, wordIndex) => {
          const wordDelay = wordIndex * 8;
          const wordOpacity = interpolate(frame, [wordDelay, wordDelay + 15], [0, 1], {
            extrapolateRight: 'clamp',
          });
          
          return (
            <span
              key={wordIndex}
              style={{
                fontFamily,
                fontWeight: '800',
                fontSize: '90px',
                color: '#1F2937',
                opacity: wordOpacity,
                display: 'inline-block',
                background: `linear-gradient(135deg, #1F2937 0%, ${primaryColor} 100%)`,
                WebkitBackgroundClip: 'text',
                WebkitTextFillColor: 'transparent',
                backgroundClip: 'text',
                lineHeight: 1.1,
                textAlign: 'center',
              }}
            >
              {word}
            </span>
          );
        })}
      </div>
      
      {/* Decorative underline - starts only after title is complete */}
      <div
        style={{
          width: underlineWidth,
          height: '4px',
          background: `linear-gradient(90deg, ${primaryColor}, ${primaryColor}60)`,
          borderRadius: '2px',
          margin: '0 auto',
          opacity: underlineOpacity,
          transition: 'none', // Ensure no CSS transitions interfere
        }}
      />
    </div>
  );
};

const StyledDateTime: React.FC<{ dateTime: string; primaryColor: string }> = ({ dateTime, primaryColor }) => {
  const frame = useCurrentFrame();
  const opacity = spring({ frame, fps: 30, from: 0, to: 1, durationInFrames: 30 });
  
  // Only animate translateY for entrance, no other positioning changes
  const entranceY = interpolate(frame, [0, 30], [30, 0], { 
    easing: Easing.out(Easing.ease),
    extrapolateRight: 'clamp' // Clamp to prevent further movement
  });
  
  const formattedDate = new Date(dateTime).toLocaleDateString('en-US', {
    weekday: 'long',
    month: 'long',
    day: 'numeric',
  });
  
  const formattedTime = new Date(dateTime).toLocaleTimeString('en-US', {
    hour: '2-digit',
    minute: '2-digit',
  });

  return (
    <div
      style={{
        position: 'absolute',
        top: '40%', // Fixed position - won't move
        left: '50%',
        transform: `translateX(-50%) translateY(${entranceY}px)`,
        opacity,
        background: 'rgba(255, 255, 255, 0.95)',
        backdropFilter: 'blur(10px)',
        padding: '30px 50px',
        borderRadius: '20px',
        border: `2px solid ${primaryColor}20`,
        boxShadow: `0 10px 40px ${primaryColor}15`,
        textAlign: 'center',
        zIndex: 100, // High z-index to stay above everything
        // Properties to prevent layout interference
        willChange: 'transform, opacity',
        isolation: 'isolate',
      }}
    >
      <div
        style={{
          fontFamily,
          fontSize: '28px',
          fontWeight: '600',
          color: '#374151',
          marginBottom: '8px',
          letterSpacing: '0.5px',
        }}
      >
        {formattedDate}
      </div>
      <div
        style={{
          fontFamily,
          fontSize: '48px',
          fontWeight: '700',
          color: primaryColor,
          letterSpacing: '1px',
        }}
      >
        {formattedTime}
      </div>
    </div>
  );
};

const EnhancedGuestList: React.FC<{ guests: {id: string, name: string}[]; primaryColor: string }> = ({ guests, primaryColor }) => {
  const frame = useCurrentFrame();
  
  if (!guests || guests.length === 0) return null;

  return (
    <div 
      style={{ 
        position: 'absolute',
        top: '60%',
        left: '50%',
        transform: 'translateX(-50%)',
        width: '90%',
        maxWidth: '900px',
        textAlign: 'center',
        zIndex: 50, // Lower z-index than datetime
      }}
    >
      {/* Header with icon */}
      <div 
        style={{ 
          marginBottom: '20px',
          opacity: interpolate(frame, [0, 20], [0, 1]),
          display: 'flex',
          justifyContent: 'center',
          width: '100%',
        }}
      >
        <div
          style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            gap: '12px',
            background: `${primaryColor}15`,
            padding: '10px 20px',
            borderRadius: '50px',
          }}
        >
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none">
            <path
              d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2M23 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75M13 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0z"
              stroke={primaryColor}
              strokeWidth="2"
              strokeLinecap="round"
              strokeLinejoin="round"
            />
          </svg>
          <span
            style={{
              fontFamily,
              fontSize: '18px',
              fontWeight: '600',
              color: primaryColor,
              letterSpacing: '0.5px',
            }}
          >
            Featured Guests
          </span>
        </div>
      </div>

      {/* Guest cards grid */}
      <div
        style={{
          display: 'flex',
          flexWrap: 'wrap',
          gap: '15px',
          justifyContent: 'center',
          alignItems: 'flex-start',
          width: '100%',
        }}
      >
        {guests.slice(0, 6).map((guest, i) => {
          const delay = i * 8;
          const opacity = interpolate(frame, [delay, delay + 25], [0, 1], {
            extrapolateRight: 'clamp',
          });
          const scale = spring({
            frame: Math.max(0, frame - delay),
            fps: 30,
            from: 0.8,
            to: 1,
            durationInFrames: 25,
            config: { damping: 10 } // Added damping to prevent overshoot
          });
          const translateY = interpolate(frame, [delay, delay + 25], [20, 0], {
            extrapolateRight: 'clamp',
            easing: Easing.out(Easing.ease),
          });

          return (
            <div
              key={guest.id}
              style={{
                opacity,
                transform: `scale(${scale}) translateY(${translateY}px)`,
                background: 'rgba(255, 255, 255, 0.9)',
                backdropFilter: 'blur(10px)',
                padding: '15px',
                borderRadius: '12px',
                border: `1px solid ${primaryColor}20`,
                boxShadow: `0 6px 20px ${primaryColor}08`,
                minWidth: '140px',
                maxWidth: '160px',
                display: 'flex',
                flexDirection: 'column',
                alignItems: 'center',
                justifyContent: 'center',
                // Prevent any layout influence
                contain: 'layout style', 
              }}
            >
              {/* Guest avatar placeholder */}
              <div
                style={{
                  width: '50px',
                  height: '50px',
                  borderRadius: '50%',
                  background: `linear-gradient(135deg, ${primaryColor}40, ${primaryColor}60)`,
                  marginBottom: '10px',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  fontFamily,
                  fontSize: '20px',
                  fontWeight: '700',
                  color: 'white',
                }}
              >
                {guest.name.charAt(0).toUpperCase()}
              </div>
              
              <div
                style={{
                  fontFamily,
                  fontSize: '14px',
                  fontWeight: '600',
                  color: '#1F2937',
                  textAlign: 'center',
                  wordBreak: 'break-word',
                }}
              >
                {guest.name}
              </div>
            </div>
          );
        })}
      </div>

      {/* Show more indicator */}
      {guests.length > 6 && (
        <div
          style={{
            marginTop: '15px',
            opacity: interpolate(frame, [guests.length * 8, guests.length * 8 + 20], [0, 1]),
            display: 'flex',
            justifyContent: 'center',
            width: '100%',
          }}
        >
          <div
            style={{
              fontFamily,
              fontSize: '14px',
              fontWeight: '500',
              color: '#6B7280',
              background: 'rgba(255, 255, 255, 0.8)',
              padding: '10px 20px',
              borderRadius: '50px',
            }}
          >
            +{guests.length - 6} more attendees
          </div>
        </div>
      )}
    </div>
  );
};

const FloatingIcon: React.FC<{ primaryColor: string }> = ({ primaryColor }) => {
  const frame = useCurrentFrame();
  
  const scale = spring({
    frame,
    fps: 30,
    from: 0,
    to: 1,
    durationInFrames: 50,
    config: { damping: 8 },
  });
  
  const float = interpolate(frame, [0, 100], [0, -10], {
    extrapolateRight: 'clamp',
    easing: Easing.inOut(Easing.ease),
  });

  return (
    <div
      style={{
        position: 'absolute',
        top: '3%',
        left: '50%',
        transform: `translateX(-50%) scale(${scale}) translateY(${float}px)`,
        background: `linear-gradient(135deg, ${primaryColor}, ${primaryColor}dd)`,
        padding: '25px',
        borderRadius: '20px',
        boxShadow: `0 15px 30px ${primaryColor}25`,
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        zIndex: 90,
      }}
    >
      <svg
        xmlns="http://www.w3.org/2000/svg"
        width="60"
        height="60"
        viewBox="0 0 24 24"
        fill="none"
        stroke="white"
        strokeWidth="2"
        strokeLinecap="round"
        strokeLinejoin="round"
      >
        <rect x="3" y="4" width="18" height="18" rx="2" ry="2"></rect>
        <line x1="16" y1="2" x2="16" y2="6"></line>
        <line x1="8" y1="2" x2="8" y2="6"></line>
        <line x1="3" y1="10" x2="21" y2="10"></line>
        <path d="m9 16 2 2 4-4" />
      </svg>
    </div>
  );
};

// --- Main Enhanced Video Component ---

export const EventVideo: React.FC<z.infer<typeof eventVideoSchema>> = ({
  name,
  startDateTime,
  guests = [],
  primaryColor,
  notes,
}) => {
  const frame = useCurrentFrame();
  const { durationInFrames } = useVideoConfig();

  return (
    <AbsoluteFill
      style={{
        background: 'linear-gradient(135deg, #f8fafc 0%, #e2e8f0 100%)',
      }}
    >
      {/* Animated background elements */}
      <AnimatedBackground primaryColor={primaryColor} />

      {/* Floating icon */}
      <Sequence from={0}>
        <FloatingIcon primaryColor={primaryColor} />
      </Sequence>

      {/* Enhanced title */}
      <Sequence from={20}>
        <ModernTitle title={name} primaryColor={primaryColor} />
      </Sequence>

      {/* Styled date time - properly positioned and stable */}
      <Sequence from={60}>
        <StyledDateTime dateTime={startDateTime} primaryColor={primaryColor} />
      </Sequence>

      {/* Enhanced guest list */}
      <Sequence from={100}>
        <EnhancedGuestList guests={guests} primaryColor={primaryColor} />
      </Sequence>

      {/* Optional notes */}
      {notes && (
        <Sequence from={140}>
          <div
            style={{
              position: 'absolute',
              top: '85%',
              left: '50%',
              transform: 'translateX(-50%)',
              opacity: interpolate(frame - 140, [0, 30], [0, 1]),
              maxWidth: '700px',
              width: '90%',
              zIndex: 80,
            }}
          >
            <div
              style={{
                background: 'rgba(255, 255, 255, 0.9)',
                backdropFilter: 'blur(10px)',
                padding: '20px 30px',
                borderRadius: '16px',
                border: `1px solid ${primaryColor}20`,
                textAlign: 'center',
                boxShadow: `0 8px 25px ${primaryColor}10`,
              }}
            >
              <p
                style={{
                  fontFamily,
                  fontSize: '16px',
                  fontWeight: '400',
                  color: '#4B5563',
                  lineHeight: 1.5,
                  margin: 0,
                }}
              >
                {notes}
              </p>
            </div>
          </div>
        </Sequence>
      )}
    </AbsoluteFill>
  );
};