import "./index.css";
import { Composition } from 'remotion';
import { EventVideo, eventVideoSchema } from './EventVideo';

export const RemotionRoot: React.FC = () => {
	return (
		<>
			<Composition
				// You can change the Composition ID here.
				id="EventVideo"
				component={EventVideo}
				// Set the video properties
				durationInFrames={180} // 6 seconds at 30fps
				fps={30}
				width={1920}
				height={1080}
				// Pass the schema for validation in the Remotion Studio
				schema={eventVideoSchema}
				defaultProps={{
					eventName: 'Chronix Project Kickoff',
					startDateTime: '2025-08-11T09:30:00Z',
					notes: 'Team meeting to discuss the monorepo structure.',
					// Add the new guests prop
					guests: [
						{ id: '1', name: 'Priya Singh' },
						{ id: '2', name: 'Rohan Sharma' },
						{ id: '3', name: 'Aisha Khan' },
					],
					primaryColor: '#6366F1', // A nice default color
				}}
			/>
		</>
	);
};