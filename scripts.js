import http from 'k6/http';

export default function () {
  const url = 'https://scootercannonball.com/api/locations';
  const payload = JSON.stringify({
    locations: [
        {
            timestamp_utc: "2022-09-24T14:18:08.185Z",
            is_background_sharing: true,
            latitude: 37.56603212,
            longitude: -122.38961644,
            timestamp_local: "2022-09-24T14:18:08.185Z"
        }
    ]
  });

  const params = {
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Basic cmlkZUBzY29vdGVyY2Fubm9uYmFsbC5jb206U2VjcmV0MTIzIQ=='
    },
  };

  http.post(url, payload, params);
}