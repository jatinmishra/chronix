'use client';

import { useState, useRef, useEffect } from 'react';
import { Player, PlayerRef } from '@remotion/player';
import { EventVideo, eventVideoSchema } from './EventVideo';
import { Button } from '../../components/ui/Button';
import { Icon } from '../../components/shared/Icon';

export const EventVideoRenderer = ({ eventData }: { eventData: any }) => {
  const playerRef = useRef<PlayerRef>(null);
  const [isRendering, setIsRendering] = useState(false);
  const [downloadUrl, setDownloadUrl] = useState<string | null>(null);
  
  // This state ensures the Player component only renders on the client side.
  const [isClient, setIsClient] = useState(false);

  useEffect(() => {
    setIsClient(true);
  }, []);

  const compositionProps = {
    ...eventData,
    guests: eventData.guests || [],
    primaryColor: '#6366F1',
  };

  const handleRecord = async () => {
    setIsRendering(true);
    setDownloadUrl(null);
    try {
      if (!playerRef.current) {
        throw new Error("Player is not ready.");
      }
      // The record method renders the video in the browser.
      const blob = await (playerRef.current as any).record();
      const url = URL.createObjectURL(blob);
      setDownloadUrl(url);
    } catch (error) {
      console.error("Failed to render video:", error);
      alert(`Error: ${error instanceof Error ? error.message : 'Could not render video.'}`);
    } finally {
      setIsRendering(false);
    }
  };

  return (
    <div className="p-6">
      <h3 className="text-2xl font-semibold mb-4">Video Preview & Export</h3>
      <div className="aspect-video w-full rounded-lg overflow-hidden border bg-black">
        {/* Only render the Player component when we are on the client */}
        {isClient && (
          <Player
            ref={playerRef}
            component={EventVideo}
            compositionWidth={1920}
            compositionHeight={1080}
            fps={30}
            durationInFrames={180}
            controls
            loop
            schema={eventVideoSchema}
            inputProps={compositionProps}
            style={{
            width: '100%',
            }}
            autoPlay
          />
        )}
      </div>
      <div className="mt-6 flex flex-col items-center gap-4">
        <Button onClick={handleRecord} className="gap-2 px-6 py-3 text-lg" disabled={isRendering}>
          <Icon name={isRendering ? 'LoaderCircle' : 'Video'} className={`w-5 h-5 ${isRendering ? 'animate-spin' : ''}`} />
          {isRendering ? 'Rendering...' : 'Render Video'}
        </Button>

        {downloadUrl && (
          <div className="text-center">
            <p className="text-muted-foreground mb-2">Your video is ready!</p>
            <a
              href={downloadUrl}
              download={`${eventData.eventName}.webm`}
              className="inline-flex items-center gap-2 text-primary font-semibold hover:underline"
            >
              <Icon name="Download" className="w-4 h-4" />
              Download Video
            </a>
          </div>
        )}
      </div>
    </div>
  );
};